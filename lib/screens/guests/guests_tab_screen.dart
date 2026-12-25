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

  Future<void> _edit(Guest? guest) async {
    final saved = await showDsDrawer<bool>(
      context: context,
      builder: (_) => _GuestSheet(guest: guest, api: _api),
    );
    if (saved ?? false) await _load();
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
          itemBuilder: (_, i) =>
              _GuestRow(guest: _guests[i], onTap: () => _edit(_guests[i])),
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
  const _GuestRow({required this.guest, required this.onTap});

  final Guest guest;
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
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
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
                    ? const Icon(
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

/// Заводим гостя или правим записанного.
class _GuestSheet extends StatefulWidget {
  const _GuestSheet({required this.guest, required this.api});

  final Guest? guest;
  final CustomersApiService api;

  @override
  State<_GuestSheet> createState() => _GuestSheetState();
}

class _GuestSheetState extends State<_GuestSheet> {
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
    setState(() {
      _busy = true;
      _error = null;
    });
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
      if (!mounted) return;
      Navigator.of(context).pop(true);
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
    return DsDrawerSheet(
      title: widget.guest == null ? l10n.guestsAdd : l10n.guestEditTitle,
      subtitle: l10n.guestSheetSubtitle,
      onClose: () => Navigator.of(context).pop(false),
      footer: DsButton.primary(
        label: l10n.save,
        expand: true,
        busy: _busy,
        onPressed: _ok ? _save : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GlassTextField(
            label: l10n.guestFullNameLabel,
            controller: _name,
            capitalizeFirst: true,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpace.s4),
          GlassTextField(
            label: l10n.phone,
            controller: _phone,
            keyboardType: TextInputType.phone,
            inputFormatters: [TurkmenLocalPhoneFormatter()],
          ),
          const SizedBox(height: AppSpace.s4),
          GlassTextField(
            label: l10n.guestAddressLabel,
            controller: _address,
            hintText: l10n.guestAddressHint,
          ),
          const SizedBox(height: AppSpace.s4),
          GlassTextField(
            label: l10n.guestBirthdayLabel,
            controller: _birthday,
            hintText: 'ДД.ММ.ГГГГ',
            keyboardType: TextInputType.number,
            inputFormatters: [BirthdayInputFormatter()],
            onChanged: (_) => setState(() {}),
            errorText: _birthdayOk ? null : l10n.guestBirthdayBad,
          ),
          const SizedBox(height: AppSpace.s4),
          GlassTextField(
            label: l10n.guestNotesLabel,
            controller: _notes,
            hintText: l10n.guestNotesHint,
            maxLines: 3,
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpace.s3),
            PayGlassNote(message: _error!),
          ],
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
