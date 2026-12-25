import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_l10n.dart';
import '../../models/guest.dart';
import '../../services/customers_api_service.dart';
import '../../utils/api_error_message.dart';
import '../../utils/colors.dart';
import '../../utils/glass_layout.dart';
import '../../utils/money.dart';
import '../../utils/phone_input_formatter.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/glass_text_field.dart';
import '../../widgets/pay_glass_kit.dart';

/// «Гости»: справочник филиала.
///
/// Он же питает подсказки в заказе, поэтому заводить гостя руками нужно редко
/// — только тех, кто ещё не делал заказ: постоянный гость попадает сюда сам,
/// закрытым счётом.
class GuestsTabScreen extends StatefulWidget {
  const GuestsTabScreen({super.key, this.api});

  final CustomersApiService? api;

  @override
  State<GuestsTabScreen> createState() => _GuestsTabScreenState();
}

class _GuestsTabScreenState extends State<GuestsTabScreen> {
  late final CustomersApiService _api =
      widget.api ?? CustomersApiService.instance;
  final TextEditingController _search = TextEditingController();
  Timer? _debounce;

  List<Guest> _guests = const [];
  int _total = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await _api.list(query: _search.text);
      if (!mounted) return;
      setState(() {
        _guests = page.items;
        _total = page.total;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = apiErrorMessage(error);
        _loading = false;
      });
    }
  }

  /// Что открыто в панели справа: гость из списка, новый гость или ничего.
  Guest? _editing;
  bool _adding = false;

  /// Состояние открытой панели: идёт ли запись и есть ли несохранённое.
  /// Новый ключ на каждое открытие — панель начинается с чистого листа.
  GlobalKey<_GuestPanelState> _panelKey = GlobalKey<_GuestPanelState>();

  /// Сколько раз пытались уйти от несохранённой правки: панель в ответ
  /// подсвечивает «Сохранить».
  int _nudge = 0;

  void _edit(Guest? guest) {
    final panel = _panelKey.currentState;
    // Пока гость записывается, выбор не меняется: ответ бокса (и его
    // ошибка) должен вернуться в ту же панель.
    if (panel != null && panel.busy) return;
    final same = guest == null ? _adding : guest.id == _editing?.id;
    if (same) return;
    // Несохранённые правки молча не выбрасываем: остаёмся на месте и
    // показываем, что с ними делать — сохранить или закрыть «×».
    if (panel != null && panel.dirty) {
      setState(() => _nudge++);
      return;
    }
    _open(guest, adding: guest == null);
  }

  void _open(Guest? guest, {required bool adding}) => setState(() {
    _editing = guest;
    _adding = adding;
    _nudge = 0;
    _panelKey = GlobalKey<_GuestPanelState>();
  });

  /// «×»: закрыть панель, правки отброшены. Пока идёт запись — ждёт.
  void _closePanel() {
    if (_panelKey.currentState?.busy ?? false) return;
    _open(null, adding: false);
  }

  /// Гость записан: панель закрывается, список перечитывается.
  Future<void> _saved() async {
    if (!mounted) return;
    _open(null, adding: false);
    await _load();
  }

  void _onSearch(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _load);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final g = GlassLayout.of(context);
    final pad = g.screenPad;

    final Widget list;
    if (_loading) {
      list = const Center(child: CircularProgressIndicator());
    } else if (_guests.isEmpty) {
      list = Center(
        child: Text(
          _search.text.trim().isEmpty
              ? l10n.guestsEmpty
              : l10n.guestsNothingFound,
          textAlign: TextAlign.center,
          style: AppStyle.body.copyWith(color: AppColors.ink3),
        ),
      );
    } else {
      list = RefreshIndicator(
        onRefresh: _load,
        // Гостей у кафе тысячи: строим только видимые.
        child: ListView.separated(
          padding: EdgeInsets.zero,
          itemCount: _guests.length,
          separatorBuilder: (_, _) => const GlassHair(),
          itemBuilder: (_, i) => _GuestRow(
            guest: _guests[i],
            selected: _guests[i].id == _editing?.id,
            onTap: () => _edit(_guests[i]),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(pad, 0, pad, pad),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: GlassCard(
              padding: const EdgeInsets.all(AppSpace.g6),
              clip: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GlassTextField.search(
                    controller: _search,
                    hintText: l10n.guestsSearchHint,
                    onChanged: _onSearch,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
                    child: Text(
                      l10n.guestsCount(_total),
                      style: AppStyle.caption.copyWith(color: AppColors.ink3),
                    ),
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.g3),
                      child: PayGlassNote(message: _error!),
                    ),
                  Expanded(child: list),
                ],
              ),
            ),
          ),
          SizedBox(width: pad),
          // Правка гостя — панелью справа, а не шторкой поверх списка.
          SizedBox(
            width: g.narrow ? g.checkWidth : 500,
            child: _GuestPanel(
              key: _panelKey,
              guest: _editing,
              adding: _adding,
              nudge: _nudge,
              api: _api,
              onSaved: _saved,
              onClose: _closePanel,
            ),
          ),
          SizedBox(width: pad),
          // Действия раздела — правой колонкой; главное здесь одно.
          SizedBox(
            width: g.actionTileWideWidth,
            child: GlassActionColumn(
              children: [
                GlassActionTile.wide(
                  label: l10n.guestsAdd,
                  icon: Icons.add,
                  tone: GlassTileTone.primary,
                  onPressed: () => _edit(null),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GuestRow extends StatelessWidget {
  const _GuestRow({
    required this.guest,
    required this.onTap,
    this.selected = false,
  });

  final Guest guest;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final under = [
      if (guest.phone != null) guest.phone!,
      if (guest.visitsCount > 0) l10n.guestVisits(guest.visitsCount),
      if (guest.birthday != null)
        l10n.guestBornOn(dayAndMonth(guest.birthday!)),
      if (guest.address != null) guest.address!,
      if (guest.notes != null) guest.notes!,
    ].join(' · ');
    final name = guest.fullName.trim();
    final initial = name.isEmpty ? '' : name.characters.first.toUpperCase();

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.inner),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          // Выбранная строка обведена чёрным.
          foregroundDecoration: selected
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.r14),
                  border: Border.all(color: AppColors.selected, width: 2),
                )
              : null,
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.soft2,
                  shape: BoxShape.circle,
                ),
                child: initial.isEmpty
                    ? const GlassGlyph.of(
                        Icons.person_outline,
                        size: 22,
                        color: AppColors.ink2,
                      )
                    : Text(
                        initial,
                        style: AppStyle.body.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
              const SizedBox(width: AppSpace.g5),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      guest.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyle.body.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (under.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        under,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyle.caption.copyWith(color: AppColors.ink3),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.g5),
              if (guest.totalSpent > 0)
                Text(
                  Money.format(guest.totalSpent),
                  maxLines: 1,
                  style: AppStyle.sum.copyWith(color: AppColors.ink),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Заводим гостя или правим записанного — в панели справа от списка.
class _GuestPanel extends StatefulWidget {
  const _GuestPanel({
    super.key,
    required this.guest,
    required this.adding,
    required this.api,
    required this.onSaved,
    required this.onClose,
    this.nudge = 0,
  });

  /// Растёт, когда от несохранённой правки пытались уйти.
  final int nudge;

  /// Кого правим; null вместе с [adding] — заводим нового.
  final Guest? guest;
  final bool adding;
  final CustomersApiService api;
  final Future<void> Function() onSaved;
  final VoidCallback onClose;

  @override
  State<_GuestPanel> createState() => _GuestPanelState();
}

class _GuestPanelState extends State<_GuestPanel> {
  late final TextEditingController _name = TextEditingController(
    text: widget.guest?.fullName ?? '',
  );
  late final TextEditingController _phone = TextEditingController(
    text: widget.guest?.phone ?? '',
  );
  late final TextEditingController _address = TextEditingController(
    text: widget.guest?.address ?? '',
  );
  late final TextEditingController _birthday = TextEditingController(
    text: birthdayToField(widget.guest?.birthday),
  );
  late final TextEditingController _notes = TextEditingController(
    text: widget.guest?.notes ?? '',
  );
  bool _busy = false;
  String? _error;

  /// Идёт запись гостя.
  bool get busy => _busy;

  /// Что стояло в полях при открытии — с чем сравнивать.
  late final List<String> _initial;

  List<String> get _texts => [
    _name.text,
    _phone.text,
    _address.text,
    _birthday.text,
    _notes.text,
  ];

  /// В полях не то, что было при открытии.
  bool get dirty {
    final now = _texts;
    for (var i = 0; i < now.length; i++) {
      if (now[i] != _initial[i]) return true;
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    _initial = _texts;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _birthday.dispose();
    _notes.dispose();
    super.dispose();
  }

  /// Дата либо пустая, либо настоящая: половина даты — не дата.
  bool get _birthdayOk =>
      _birthday.text.trim().isEmpty || birthdayToIso(_birthday.text) != null;

  bool get _ok => !_busy && _name.text.trim().isNotEmpty && _birthdayOk;

  Future<void> _save() async {
    // Флаг — до первого await: два касания одного кадра записали бы дважды.
    if (!_ok) return;
    _busy = true;
    setState(() => _error = null);
    try {
      final guest = widget.guest;
      if (guest == null) {
        await widget.api.create(
          fullName: _name.text.trim(),
          phone: _phone.text,
          address: _address.text,
          birthday: birthdayToIso(_birthday.text),
          notes: _notes.text,
        );
      } else {
        await widget.api.update(
          guest.id,
          fullName: _name.text.trim(),
          phone: _phone.text,
          address: _address.text,
          birthday: birthdayToIso(_birthday.text) ?? '',
          notes: _notes.text,
        );
      }
      // До проверки mounted: гость записан, список надо перечитать, что бы
      // ни стало с панелью.
      await widget.onSaved();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        // Занятый номер — не сбой, а ответ: кассир увидит, за кем он записан.
        _error = apiErrorMessage(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final guest = widget.guest;
    final quiet = AppStyle.caption.copyWith(
      color: AppColors.ink3,
      fontWeight: FontWeight.w600,
    );

    // Никого не выбрали: панель говорит, что с ней делать.
    if (guest == null && !widget.adding) {
      return GlassCard(
        padding: const EdgeInsets.all(22),
        child: Center(
          child: Text(
            l10n.guestSheetSubtitle,
            textAlign: TextAlign.center,
            style: AppStyle.body.copyWith(color: AppColors.ink3),
          ),
        ),
      );
    }

    final nudged = widget.nudge > 0 && dirty;
    final name = guest?.fullName.trim() ?? '';
    final under = guest == null
        ? l10n.guestSheetSubtitle
        : [
            if (guest.visitsCount > 0) l10n.guestVisits(guest.visitsCount),
            if (guest.totalSpent > 0) Money.format(guest.totalSpent),
          ].join(' · ');

    final phoneField = GlassTextField(
      key: const ValueKey('guest-phone'),
      label: l10n.phone,
      controller: _phone,
      keyboardType: TextInputType.phone,
      inputFormatters: [TurkmenLocalPhoneFormatter()],
      fillColor: AppColors.soft,
    );
    final birthdayField = GlassTextField(
      key: const ValueKey('guest-birthday'),
      label: l10n.guestBirthdayLabel,
      controller: _birthday,
      hintText: 'ДД.ММ.ГГГГ',
      keyboardType: TextInputType.number,
      inputFormatters: [BirthdayInputFormatter()],
      fillColor: AppColors.soft,
      onChanged: (_) => setState(() {}),
      errorText: _birthdayOk ? null : l10n.guestBirthdayBad,
    );

    return GlassCard(
      key: const ValueKey('guest-panel'),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.soft2,
                  shape: BoxShape.circle,
                ),
                child: name.isEmpty
                    ? const GlassGlyph(
                        GlassIcons.user,
                        size: 24,
                        color: AppColors.ink2,
                      )
                    : Text(
                        name.characters.first.toUpperCase(),
                        style: AppStyle.sum.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
              ),
              const SizedBox(width: AppSpace.g6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      guest == null ? l10n.guestsAdd : guest.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppStyle.title.copyWith(
                        fontSize: 20,
                        color: AppColors.ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (under.isNotEmpty)
                      Text(
                        under,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: quiet.copyWith(color: AppColors.ink2),
                      ),
                  ],
                ),
              ),
              GlassIconButton(
                icon: Icons.close,
                tooltip: l10n.cancel,
                level: GlassLevel.strong,
                size: AppLayout.touchMin,
                onPressed: widget.onClose,
              ),
            ],
          ),
          const SizedBox(height: AppSpace.g6),
          // Поля листаются, если не вошли; «Сохранить» остаётся на месте.
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GlassTextField(
                    key: const ValueKey('guest-name'),
                    label: l10n.guestFullNameLabel,
                    controller: _name,
                    capitalizeFirst: true,
                    fillColor: AppColors.soft,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: AppSpace.g6),
                  // Телефон и день рождения рядом, как на макете; на узком
                  // экране номер в половину панели не входит — друг под другом.
                  if (GlassLayout.of(context).narrow) ...[
                    phoneField,
                    const SizedBox(height: AppSpace.g6),
                    birthdayField,
                  ] else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: phoneField),
                        const SizedBox(width: AppSpace.g5),
                        Expanded(child: birthdayField),
                      ],
                    ),
                  const SizedBox(height: AppSpace.g6),
                  GlassTextField(
                    key: const ValueKey('guest-address'),
                    label: l10n.guestAddressLabel,
                    controller: _address,
                    hintText: l10n.guestAddressHint,
                    fillColor: AppColors.soft,
                  ),
                  const SizedBox(height: AppSpace.g6),
                  GlassTextField(
                    key: const ValueKey('guest-notes'),
                    label: l10n.guestNotesLabel,
                    controller: _notes,
                    hintText: l10n.guestNotesHint,
                    minLines: 3,
                    maxLines: 5,
                    fillColor: AppColors.soft,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpace.g5),
                    PayGlassNote(message: _error!),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.g5),
          if (guest != null) ...[
            Text(l10n.guestSheetSubtitle, maxLines: 2, style: quiet),
            const SizedBox(height: AppSpace.g4),
          ],
          // Чёрная, а не красная: красная на этом экране — «Новый гость».
          // От несохранённой правки пытались уйти к другому гостю: говорим,
          // что делать, и обводим «Сохранить».
          if (nudged) ...[
            PayGlassNote(
              key: const ValueKey('guest-unsaved'),
              message: l10n.payGlassGuestUnsaved,
              danger: false,
              maxLines: 2,
            ),
            const SizedBox(height: AppSpace.g4),
          ],
          DecoratedBox(
            decoration: ShapeDecoration(
              shape: StadiumBorder(
                side: nudged
                    ? const BorderSide(color: AppColors.waitInk, width: 3)
                    : BorderSide.none,
              ),
            ),
            child: Padding(
              padding: EdgeInsets.all(nudged ? 4 : 0),
              child: PayGlassBusy(
                busy: _busy,
                dark: true,
                child: GlassPill(
                  label: l10n.save,
                  icon: Icons.check,
                  tone: GlassPillTone.selected,
                  height: 56,
                  expand: true,
                  onPressed: _ok ? _save : null,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// День рождения
//
// Бокс хранит дату как ГГГГ-ММ-ДД, а кассир набирает ДД.ММ.ГГГГ на цифровой
// клавиатуре. Календарь здесь был бы хуже: год рождения листать мышкой долго,
// а восемь цифр набираются за секунду.
// ─────────────────────────────────────────────────────────────────────────────

/// Проставляет точки, пока набирают дату, и дальше восьми цифр не пускает.
class BirthdayInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final kept = digits.length > 8 ? digits.substring(0, 8) : digits;
    final out = StringBuffer();
    for (var i = 0; i < kept.length; i++) {
      if (i == 2 || i == 4) out.write('.');
      out.write(kept[i]);
    }
    final text = out.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// ГГГГ-ММ-ДД от бокса → ДД.ММ.ГГГГ в поле.
String birthdayToField(String? iso) {
  if (iso == null || iso.length < 10) return '';
  return '${iso.substring(8, 10)}.${iso.substring(5, 7)}.${iso.substring(0, 4)}';
}

/// ДД.ММ.ГГГГ из поля → ГГГГ-ММ-ДД для бокса; `null`, если дата не дата.
String? birthdayToIso(String field) {
  final digits = field.replaceAll(RegExp(r'\D'), '');
  if (digits.length != 8) return null;
  final day = int.parse(digits.substring(0, 2));
  final month = int.parse(digits.substring(2, 4));
  final year = int.parse(digits.substring(4, 8));
  if (month < 1 || month > 12 || day < 1 || year < 1900) return null;
  final date = DateTime(year, month, day);
  // DateTime сам чинит 31 февраля на 3 марта — такую дату не берём.
  if (date.day != day || date.month != month || date.year != year) return null;
  if (date.isAfter(DateTime.now())) return null;
  return '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
}

/// «21.03» — в списке год не нужен, нужен повод поздравить.
String dayAndMonth(String iso) =>
    iso.length < 10 ? iso : '${iso.substring(8, 10)}.${iso.substring(5, 7)}';
