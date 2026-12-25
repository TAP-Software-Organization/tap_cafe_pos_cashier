import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../services/settings_api_service.dart';
import '../../utils/guest_delay.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../widgets/buttons.dart';
import '../../widgets/ds/ds.dart';
import 'shared/system_settings_section.dart';
import 'shared/system_settings_section_switcher.dart';
import 'shared/settings_card.dart';

/// Which orders the branch is taking, and the rules its bookings follow.
///
/// Everything here guards the guest's side — the tablets and the website.
/// The till is never stopped by it: a cashier takes a phone order whatever
/// the tablets are doing.
class OrderingTab extends StatefulWidget {
  const OrderingTab({
    super.key,
    required this.onSectionSelected,
    required this.visibleSections,
    this.api,
  });

  final ValueChanged<SystemSettingsSection> onSectionSelected;
  final List<SystemSettingsSection> visibleSections;

  /// Injectable so the screen can be tested without a server.
  final SettingsApiService? api;

  @override
  State<OrderingTab> createState() => _OrderingTabState();
}

class _OrderingTabState extends State<OrderingTab> {
  late final SettingsApiService _api = widget.api ?? SettingsApiService();

  BranchSettings? _settings;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  final _horizon = TextEditingController();
  final _hold = TextEditingController();
  final _lastSeating = TextEditingController();
  final _cancelWindow = TextEditingController();
  final _delay = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _horizon.dispose();
    _hold.dispose();
    _lastSeating.dispose();
    _cancelWindow.dispose();
    _delay.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final s = await _api.fetch();
      if (!mounted) return;
      setState(() {
        _settings = s;
        _horizon.text = '${s.bookingHorizonDays}';
        _hold.text = '${s.tableHoldMinutes}';
        _lastSeating.text = '${s.lastSeatingMinutes}';
        _cancelWindow.text = '${s.kitchenCancelMinutes ?? ''}';
        _delay.text = '${s.delayPercent ?? 0}';
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = '$error';
        _loading = false;
      });
    }
  }

  /// Each switch saves on the spot. They are single decisions a manager makes
  /// in the middle of service — "stop taking delivery" is not something to
  /// leave sitting behind a Save button nobody pressed.
  Future<void> _patch(Future<BranchSettings> Function() call) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final saved = await call();
      if (!mounted) return;
      setState(() {
        _settings = saved;
        _delay.text = '${saved.delayPercent ?? 0}';
        _saving = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = '$error';
      });
    }
  }

  Future<void> _pauseFor(int minutes) => _patch(
    () => _api.update(
      setOrdersPausedUntil: true,
      ordersPausedUntil: DateTime.now().add(Duration(minutes: minutes)),
    ),
  );

  /// «Не успеваем на N%» (#170). Сохраняется сразу, как пауза: это решение
  /// посреди смены, а не настройка, которую потом кто-то сохранит.
  Future<void> _setDelay(int percent) =>
      _patch(() => _api.update(delayPercent: percent));

  /// Набранное руками число, если оно в 0–300; иначе null.
  int? get _typedDelay {
    final n = int.tryParse(_delay.text.trim());
    return n != null && n >= 0 && n <= delayPercentMax ? n : null;
  }

  Future<void> _resume() =>
      _patch(() => _api.update(setOrdersPausedUntil: true));

  Future<void> _saveBookingNumbers() =>
      _patch(
        () => _api.update(
          bookingHorizonDays: int.tryParse(_horizon.text.trim()),
          tableHoldMinutes: int.tryParse(_hold.text.trim()),
          lastSeatingMinutes: int.tryParse(_lastSeating.text.trim()),
        ),
      ).then((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10nOfRead(context).settingsSavedToast)),
        );
      });

  /// Окно отмены после кухни. Пустое или не число — не отправляется: бокс
  /// оставит то, что было, а не обнулит окно молча.
  Future<void> _saveCancelWindow() =>
      _patch(
        () => _api.update(
          kitchenCancelMinutes: int.tryParse(_cancelWindow.text.trim()),
        ),
      ).then((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10nOfRead(context).settingsSavedToast)),
        );
      });

  /// Holidays are kept as a whole list, so adding or dropping one sends the
  /// rest back with it — the server cleans and de-duplicates by date.
  Future<void> _removeSpecialDay(SpecialDay day) {
    final rest = [
      for (final d in _settings!.specialDays)
        if (d.date != day.date) d,
    ];
    return _patch(() => _api.update(specialDays: rest));
  }

  Future<void> _addSpecialDay() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final ymd =
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
    // Closed is the common case by a long way — a cafe adds a date here
    // because it is shutting for it.
    await _patch(
      () => _api.update(
        specialDays: [
          ..._settings!.specialDays,
          SpecialDay(date: ymd, closed: true),
        ],
      ),
    );
  }

  static String _clock(DateTime when) {
    final local = when.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final s = _settings;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SystemSettingsSectionSwitcher(
                selected: SystemSettingsSection.ordering,
                onSelected: widget.onSectionSelected,
                visibleSections: widget.visibleSections,
              ),
            ],
          ),
        ),
        if (_loading || s == null)
          const Expanded(child: Center(child: CircularProgressIndicator()))
        else
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SettingsCard(
                      title: l10n.orderingChannels,
                      hint: l10n.orderingChannelsHint,
                      children: [
                        SettingsSwitch(
                          label: l10n.channelDineIn,
                          value: s.dineInEnabled,
                          onChanged: _saving
                              ? (_) {}
                              : (v) =>
                                    _patch(() => _api.update(dineInEnabled: v)),
                        ),
                        SettingsSwitch(
                          label: l10n.channelDelivery,
                          value: s.deliveryEnabled,
                          onChanged: _saving
                              ? (_) {}
                              : (v) => _patch(
                                  () => _api.update(deliveryEnabled: v),
                                ),
                        ),
                        SettingsSwitch(
                          label: l10n.channelTakeaway,
                          value: s.takeawayEnabled,
                          onChanged: _saving
                              ? (_) {}
                              : (v) => _patch(
                                  () => _api.update(takeawayEnabled: v),
                                ),
                        ),
                      ],
                    ),
                    SettingsCard(
                      title: l10n.pauseOrders,
                      hint: l10n.pauseOrdersHint,
                      children: [
                        if (s.ordersPausedUntil != null) ...[
                          Text(
                            l10n.pausedUntil(_clock(s.ordersPausedUntil!)),
                            style: AppStyle.b1Semibold.copyWith(
                              color: AppColors.textBrand,
                            ),
                          ),
                          const SizedBox(height: 12),
                          AppButton.primary(
                            onPressed: _saving ? () {} : _resume,
                            text: l10n.resumeOrders,
                            style: AppStyle.b1Semibold,
                            boxShadow: const [],
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ] else
                          Wrap(
                            spacing: 10,
                            children: [
                              for (final minutes in [15, 30, 60])
                                AppButton(
                                  onPressed: _saving
                                      ? () {}
                                      : () => _pauseFor(minutes),
                                  text: l10n.pauseForMinutes(minutes),
                                  width: 110,
                                  bordered: true,
                                  color: AppColors.cardBackground,
                                  textColor: AppColors.textPrimary,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                    // Только у бокса, который знает это правило: старый
                    // поле не отдаёт, и настройка, которая ничего не
                    // меняет, хуже, чем её отсутствие.
                    if (s.kitchenCancelMinutes != null)
                      SettingsCard(
                        key: const ValueKey('kitchen-cancel-window'),
                        title: l10n.kitchenCancelWindow,
                        hint: l10n.kitchenCancelWindowHint,
                        children: [
                          SettingsNumberField(
                            controller: _cancelWindow,
                            label: l10n.kitchenCancelMinutesLabel,
                            width: 240,
                          ),
                          const SizedBox(height: 16),
                          AppButton.primary(
                            onPressed: _saving ? () {} : _saveCancelWindow,
                            text: _saving ? '…' : l10n.save,
                            style: AppStyle.b1Semibold,
                            boxShadow: const [],
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ],
                      ),
                    // Расул, 24 дек 2026: одним кафе удобно, другим мешает.
                    // Старый бокс поля не отдаёт — тогда и карточки нет.
                    if (s.waiterCanCancelAccepted != null)
                      SettingsCard(
                        key: const ValueKey('waiter-cancel-accepted'),
                        title: l10n.waiterCancelTitle,
                        hint: s.waiterCanCancelAccepted!
                            ? l10n.waiterCancelOnHint
                            : l10n.waiterCancelOffHint,
                        children: [
                          SettingsSwitch(
                            label: l10n.waiterCancelSwitch,
                            value: s.waiterCanCancelAccepted!,
                            onChanged: _saving
                                ? (_) {}
                                : (v) => _patch(
                                    () =>
                                        _api.update(waiterCanCancelAccepted: v),
                                  ),
                          ),
                        ],
                      ),
                    // #170: бокс, который поля ещё не знает, отдаёт null —
                    // тогда и карточки нет.
                    if (s.delayPercent != null)
                      SettingsCard(
                        title: l10n.delayCardTitle,
                        hint: l10n.delayCardHint,
                        children: [
                          Wrap(
                            spacing: 8,
                            children: [
                              for (final q in delayPercentQuick)
                                DsTagChip(
                                  label: '$q%',
                                  selected: s.delayPercent == q,
                                  onTap: _saving ? null : () => _setDelay(q),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              SettingsNumberField(
                                controller: _delay,
                                label: l10n.delayRunningBehindBy,
                                suffix: '%',
                                width: 260,
                                onChanged: (_) => setState(() {}),
                              ),
                              if (_typedDelay != null &&
                                  _typedDelay != s.delayPercent)
                                AppButton.primary(
                                  onPressed: _saving
                                      ? () {}
                                      : () => _setDelay(_typedDelay!),
                                  text: _saving ? '…' : l10n.save,
                                  width: 140,
                                  style: AppStyle.b1Semibold,
                                  boxShadow: const [],
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _typedDelay == null
                                ? l10n.delayRange(delayPercentMax)
                                : l10n.delayExample(
                                    20,
                                    guestMinutes(20, _typedDelay!),
                                  ),
                            style: AppStyle.b3Regular.copyWith(
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    SettingsCard(
                      title: l10n.bookingRules,
                      children: [
                        SettingsSwitch(
                          label: l10n.acceptsReservationsLabel,
                          hint: l10n.guestOnlySetting,
                          value: s.acceptsReservations,
                          onChanged: _saving
                              ? (_) {}
                              : (v) => _patch(
                                  () => _api.update(acceptsReservations: v),
                                ),
                        ),
                        SettingsSwitch(
                          label: l10n.allowsPreorderLabel,
                          hint: l10n.guestOnlySetting,
                          value: s.allowsPreorder,
                          onChanged: _saving
                              ? (_) {}
                              : (v) => _patch(
                                  () => _api.update(allowsPreorder: v),
                                ),
                        ),
                        const SizedBox(height: 16),
                        Text(l10n.bookingSlotLabel, style: AppStyle.b2Semibold),
                        const SizedBox(height: 8),
                        // The server takes these three and no others, and its
                        // own database refuses anything else.
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final slot in [15, 30, 60])
                              DsTagChip(
                                label: '$slot',
                                selected: s.bookingSlotMinutes == slot,
                                onTap: _saving
                                    ? null
                                    : () => _patch(
                                        () => _api.update(
                                          bookingSlotMinutes: slot,
                                        ),
                                      ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Wrap(
                          spacing: 16,
                          runSpacing: 16,
                          children: [
                            SettingsNumberField(
                              controller: _horizon,
                              label: l10n.bookingHorizonLabel,
                              width: 170,
                            ),
                            SettingsNumberField(
                              controller: _hold,
                              label: l10n.tableHoldLabel,
                              width: 170,
                            ),
                            SettingsNumberField(
                              controller: _lastSeating,
                              label: l10n.lastSeatingLabel,
                              width: 240,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        AppButton.primary(
                          onPressed: _saving ? () {} : _saveBookingNumbers,
                          text: _saving ? '…' : l10n.save,
                          style: AppStyle.b1Semibold,
                          boxShadow: const [],
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ],
                    ),
                    SettingsCard(
                      title: l10n.specialDays,
                      hint: l10n.specialDaysHint,
                      children: [
                        if (s.specialDays.isEmpty)
                          Text(
                            '—',
                            style: AppStyle.b2Regular.copyWith(
                              color: AppColors.textTertiary,
                            ),
                          ),
                        for (final day in s.specialDays)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    day.closed
                                        ? '${day.date} · ${l10n.specialDayClosed}'
                                        : '${day.date} · ${day.opensAt}–${day.closesAt}',
                                    style: AppStyle.b1Regular,
                                  ),
                                ),
                                if (day.note != null && day.note!.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: Text(
                                      day.note!,
                                      style: AppStyle.b3Regular.copyWith(
                                        color: AppColors.textTertiary,
                                      ),
                                    ),
                                  ),
                                IconButton(
                                  onPressed: _saving
                                      ? null
                                      : () => _removeSpecialDay(day),
                                  icon: const Icon(Icons.close, size: 18),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 8),
                        AppButton(
                          onPressed: _saving ? () {} : _addSpecialDay,
                          text: l10n.specialDayAdd,
                          width: 200,
                          bordered: true,
                          color: AppColors.cardBackground,
                          textColor: AppColors.textPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ],
                    ),
                    if (_error != null)
                      Text(
                        _error!,
                        style: AppStyle.b2Regular.copyWith(
                          color: AppColors.textError,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
