import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_l10n.dart';
import '../../models/guest.dart';
import '../../services/customers_api_service.dart';
import '../../utils/api_error_message.dart';
import '../../utils/colors.dart';
import '../../utils/money.dart';
import '../../utils/phone_input_formatter.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';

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

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpace.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  width: 320,
                  child: DsField(
                    label: '',
                    controller: _search,
                    hintText: l10n.guestsSearchHint,
                    onChanged: (_) {
                      _debounce?.cancel();
                      _debounce = Timer(
                        const Duration(milliseconds: 300),
                        _load,
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: AppSpace.s4),
              DsButton.primary(
                label: l10n.guestsAdd,
                icon: Icons.person_add_alt_1_outlined,
                onPressed: () => _edit(null),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s4),
          Text(
            l10n.guestsCount(_total),
            style: AppStyle.b2Regular.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpace.s3),
          if (_error != null)
            Text(
              _error!,
              style: AppStyle.b2Regular.copyWith(color: AppColors.textError),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _guests.isEmpty
                ? Center(
                    child: Text(
                      _search.text.trim().isEmpty
                          ? l10n.guestsEmpty
                          : l10n.guestsNothingFound,
                      style: AppStyle.b2Regular.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    // Гостей у кафе тысячи: строим только видимые.
                    child: ListView.separated(
                      itemCount: _guests.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpace.s2),
                      itemBuilder: (_, i) => _GuestRow(
                        guest: _guests[i],
                        onTap: () => _edit(_guests[i]),
                      ),
                    ),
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
    return Material(
      color: AppColors.backgroundSecondary,
      borderRadius: BorderRadius.circular(AppRadius.r12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.r12),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s4),
          child: Row(
            children: [
              const Icon(Icons.person_outline, color: AppColors.textSecondary),
              const SizedBox(width: AppSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(guest.fullName, style: AppStyle.b1Medium),
                    if (under.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        under,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppStyle.paraXs.copyWith(
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.s3),
              if (guest.totalSpent > 0)
                Text(
                  Money.format(guest.totalSpent),
                  style: AppStyle.b1Semibold,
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
          DsField(
            label: l10n.guestFullNameLabel,
            controller: _name,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpace.s4),
          DsField(
            label: l10n.phone,
            controller: _phone,
            keyboardType: TextInputType.phone,
            inputFormatters: [TurkmenLocalPhoneFormatter()],
          ),
          const SizedBox(height: AppSpace.s4),
          DsField(
            label: l10n.guestAddressLabel,
            controller: _address,
            hintText: l10n.guestAddressHint,
          ),
          const SizedBox(height: AppSpace.s4),
          DsField(
            label: l10n.guestBirthdayLabel,
            controller: _birthday,
            hintText: 'ДД.ММ.ГГГГ',
            keyboardType: TextInputType.number,
            inputFormatters: [BirthdayInputFormatter()],
            onChanged: (_) => setState(() {}),
            errorText: _birthdayOk ? null : l10n.guestBirthdayBad,
          ),
          const SizedBox(height: AppSpace.s4),
          DsField(
            label: l10n.guestNotesLabel,
            controller: _notes,
            hintText: l10n.guestNotesHint,
            maxLines: 3,
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpace.s3),
            Text(
              _error!,
              style: AppStyle.b2Regular.copyWith(color: AppColors.textError),
            ),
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
