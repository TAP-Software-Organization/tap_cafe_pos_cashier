import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../services/settings_api_service.dart';
import '../../utils/guest_delay.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/glass_section_scaffold.dart';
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

  /// Выключатель, который сохраняется сразу. Пока идёт сохранение, строка
  /// видна, но второе нажатие не уходит.
  ValueChanged<bool> _toggle(Future<BranchSettings> Function(bool) call) =>
      _saving ? (_) {} : (v) => _patch(() => call(v));

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final s = _settings;
    final loading = _loading || s == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SystemSettingsTabHead(
          selected: SystemSettingsSection.ordering,
          onSelected: widget.onSectionSelected,
          visibleSections: widget.visibleSections,
        ),
        Expanded(
          child: SettingsTabBody(
            loading: loading,
            actions: [
              // Красного здесь нет: выключатели сохраняются сразу, а у
              // чисел своя чёрная «Сохранить» в каждой части.
              if (!loading)
                GlassSectionAction(
                  label: l10n.specialDayAdd,
                  icon: Icons.calendar_today_outlined,
                  onPressed: _saving ? null : _addSpecialDay,
                ),
            ],
            children: loading
                ? const []
                : [
                    // Каждая настройка «да/нет» — одна строка
                    // `SettingsSwitch`; новая добавляется такой же строкой.
                    SettingsCard(
                      title: l10n.orderingChannels,
                      hint: l10n.orderingChannelsHint,
                      children: [
                        SettingsSwitch(
                          label: l10n.channelDineIn,
                          value: s.dineInEnabled,
                          onChanged: _toggle(
                            (v) => _api.update(dineInEnabled: v),
                          ),
                        ),
                        SettingsSwitch(
                          label: l10n.channelDelivery,
                          value: s.deliveryEnabled,
                          onChanged: _toggle(
                            (v) => _api.update(deliveryEnabled: v),
                          ),
                        ),
                        SettingsSwitch(
                          label: l10n.channelTakeaway,
                          value: s.takeawayEnabled,
                          onChanged: _toggle(
                            (v) => _api.update(takeawayEnabled: v),
                          ),
                        ),
                      ],
                    ),
                    SettingsCard(
                      title: l10n.pauseOrders,
                      hint: l10n.pauseOrdersHint,
                      children: [
                        if (s.ordersPausedUntil != null)
                          Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              GlassChip(
                                label: l10n.pausedUntil(
                                  _clock(s.ordersPausedUntil!),
                                ),
                                kind: GlassChipKind.wait,
                              ),
                              SettingsButton(
                                label: l10n.resumeOrders,
                                primary: true,
                                onPressed: _saving ? null : _resume,
                              ),
                            ],
                          )
                        else
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final minutes in [15, 30, 60])
                                SettingsButton(
                                  label: l10n.pauseForMinutes(minutes),
                                  onPressed: _saving
                                      ? null
                                      : () => _pauseFor(minutes),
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
                          _NumbersRow(
                            fields: [
                              SettingsNumberField(
                                controller: _cancelWindow,
                                label: l10n.kitchenCancelMinutesLabel,
                                width: 240,
                              ),
                            ],
                            save: SettingsButton(
                              label: _saving ? '…' : l10n.save,
                              primary: true,
                              onPressed: _saving ? null : _saveCancelWindow,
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
                          SettingsChoice<int>(
                            value: s.delayPercent,
                            onChanged: _saving ? null : _setDelay,
                            items: [
                              for (final q in delayPercentQuick) (q, '$q%'),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _NumbersRow(
                            fields: [
                              SettingsNumberField(
                                controller: _delay,
                                label: l10n.delayRunningBehindBy,
                                suffix: '%',
                                width: 260,
                                onChanged: (_) => setState(() {}),
                              ),
                            ],
                            save:
                                _typedDelay != null &&
                                    _typedDelay != s.delayPercent
                                ? SettingsButton(
                                    label: _saving ? '…' : l10n.save,
                                    primary: true,
                                    onPressed: _saving
                                        ? null
                                        : () => _setDelay(_typedDelay!),
                                  )
                                : null,
                          ),
                          const SizedBox(height: 8),
                          SettingsNote(
                            _typedDelay == null
                                ? l10n.delayRange(delayPercentMax)
                                : l10n.delayExample(
                                    20,
                                    guestMinutes(20, _typedDelay!),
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
                          onChanged: _toggle(
                            (v) => _api.update(acceptsReservations: v),
                          ),
                        ),
                        SettingsSwitch(
                          label: l10n.allowsPreorderLabel,
                          hint: l10n.guestOnlySetting,
                          value: s.allowsPreorder,
                          onChanged: _toggle(
                            (v) => _api.update(allowsPreorder: v),
                          ),
                        ),
                        const SizedBox(height: 14),
                        // The server takes these three and no others, and its
                        // own database refuses anything else.
                        SettingsChoice<int>(
                          label: l10n.bookingSlotLabel,
                          value: s.bookingSlotMinutes,
                          onChanged: _saving
                              ? null
                              : (slot) => _patch(
                                  () => _api.update(bookingSlotMinutes: slot),
                                ),
                          items: [
                            for (final slot in [15, 30, 60]) (slot, '$slot'),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _NumbersRow(
                          fields: [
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
                          save: SettingsButton(
                            label: _saving ? '…' : l10n.save,
                            primary: true,
                            onPressed: _saving ? null : _saveBookingNumbers,
                          ),
                        ),
                      ],
                    ),
                    SettingsCard(
                      title: l10n.specialDays,
                      hint: l10n.specialDaysHint,
                      children: [
                        if (s.specialDays.isEmpty) const SettingsNote('—'),
                        for (final day in s.specialDays)
                          Container(
                            constraints: const BoxConstraints(minHeight: 56),
                            decoration: const BoxDecoration(
                              border: Border(
                                bottom: BorderSide(color: AppColors.hair),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    day.closed
                                        ? '${day.date} · ${l10n.specialDayClosed}'
                                        : '${day.date} · ${day.opensAt}–${day.closesAt}',
                                    style: AppStyle.body.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                ),
                                if (day.note != null && day.note!.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: SettingsNote(day.note!),
                                  ),
                                IconButton(
                                  onPressed: _saving
                                      ? null
                                      : () => _removeSpecialDay(day),
                                  constraints: const BoxConstraints(
                                    minWidth: AppLayout.touchMin,
                                    minHeight: AppLayout.touchMin,
                                  ),
                                  icon: const GlassGlyph.of(
                                    Icons.close,
                                    size: 18,
                                    color: AppColors.ink3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: SettingsNote(_error!, color: AppColors.tintInk),
                      ),
                  ],
          ),
        ),
      ],
    );
  }
}

/// Поля чисел в ряд и чёрная «Сохранить» этой части за ними, по нижней
/// кромке полей. Не входят — переносятся.
class _NumbersRow extends StatelessWidget {
  const _NumbersRow({required this.fields, this.save});

  final List<Widget> fields;
  final Widget? save;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 12,
    crossAxisAlignment: WrapCrossAlignment.end,
    children: [
      ...fields,
      if (save != null)
        Padding(padding: const EdgeInsets.only(bottom: 4), child: save),
    ],
  );
}
