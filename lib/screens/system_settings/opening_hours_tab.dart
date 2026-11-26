import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../services/settings_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../widgets/buttons.dart';
import 'shared/system_settings_section.dart';
import 'shared/system_settings_section_switcher.dart';
import 'shared/settings_card.dart';

/// When the doors are open.
///
/// A day may hold more than one range, which is the whole point: a kitchen
/// that shuts between lunch and dinner could not say so before, because the
/// box kept one row per weekday.
class OpeningHoursTab extends StatefulWidget {
  const OpeningHoursTab({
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
  State<OpeningHoursTab> createState() => _OpeningHoursTabState();
}

class _OpeningHoursTabState extends State<OpeningHoursTab> {
  late final SettingsApiService _api = widget.api ?? SettingsApiService();

  /// Weekday to its ranges, 0 = Sunday. A day with no ranges and no closed
  /// row has simply never been filled in.
  final Map<int, List<BranchHoursRow>> _week = {};
  OpeningHours? _state;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final hours = await _api.fetchHours();
      if (!mounted) return;
      setState(() {
        _state = hours;
        _week.clear();
        for (final row in hours.hours) {
          _week.putIfAbsent(row.weekday, () => []).add(row);
        }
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

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final rows = [
        for (final day in _week.entries)
          for (final row in day.value) row,
      ];
      final saved = await _api.saveHours(rows);
      if (!mounted) return;
      setState(() {
        _state = saved;
        _saving = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10nOfRead(context).hoursSaved)));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = '$error';
      });
    }
  }

  String _weekdayName(BuildContext context, int weekday) {
    final l10n = l10nOf(context);
    return [
      l10n.weekdaySun,
      l10n.weekdayMon,
      l10n.weekdayTue,
      l10n.weekdayWed,
      l10n.weekdayThu,
      l10n.weekdayFri,
      l10n.weekdaySat,
    ][weekday];
  }

  bool _isClosed(int weekday) =>
      (_week[weekday] ?? const []).any((r) => r.isClosed);

  void _setClosed(int weekday, bool closed) {
    setState(() {
      _week[weekday] = closed
          ? [
              BranchHoursRow(
                weekday: weekday,
                opensAt: '00:00',
                closesAt: '00:00',
                isClosed: true,
              ),
            ]
          : [
              BranchHoursRow(
                weekday: weekday,
                opensAt: '09:00',
                closesAt: '23:00',
              ),
            ];
    });
  }

  Future<void> _pickTime(int weekday, int index, bool opening) async {
    final row = _week[weekday]![index];
    final current = (opening ? row.opensAt : row.closesAt).split(':');
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.tryParse(current.first) ?? 9,
        minute: int.tryParse(current.last) ?? 0,
      ),
    );
    if (picked == null || !mounted) return;
    final text =
        '${picked.hour.toString().padLeft(2, '0')}:'
        '${picked.minute.toString().padLeft(2, '0')}';
    setState(() {
      _week[weekday]![index] = opening
          ? row.copyWith(opensAt: text)
          : row.copyWith(closesAt: text);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final state = _state;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SystemSettingsSectionSwitcher(
                selected: SystemSettingsSection.openingHours,
                onSelected: widget.onSectionSelected,
                visibleSections: widget.visibleSections,
              ),
            ],
          ),
        ),
        if (_loading || state == null)
          const Expanded(child: Center(child: CircularProgressIndicator()))
        else
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SettingsCard(
                      title: l10n.openingHoursTab,
                      hint: l10n.hoursHint,
                      children: [
                        // What the server itself makes of the week, so a
                        // manager can see the answer rather than work it out
                        // from seven rows of times.
                        Text(
                          _week.isEmpty
                              ? l10n.hoursNotSet
                              : state.isOpen
                              ? l10n.hoursOpenNow(state.closesAt ?? '—')
                              : l10n.hoursClosedNow(state.opensAt ?? '—'),
                          style: AppStyle.b2Semibold.copyWith(
                            color: state.isOpen
                                ? AppColors.textSuccess
                                : AppColors.textTertiary,
                          ),
                        ),
                        const SizedBox(height: 20),
                        for (var weekday = 1; weekday <= 7; weekday++)
                          _DayRow(
                            weekday: weekday % 7,
                            name: _weekdayName(context, weekday % 7),
                            rows: _week[weekday % 7] ?? const [],
                            closed: _isClosed(weekday % 7),
                            closedLabel: l10n.hoursClosedDay,
                            addLabel: l10n.hoursAddRange,
                            onClosedChanged: (v) => _setClosed(weekday % 7, v),
                            onPick: (index, opening) =>
                                _pickTime(weekday % 7, index, opening),
                            onAdd: () => setState(() {
                              _week
                                  .putIfAbsent(weekday % 7, () => [])
                                  .add(
                                    BranchHoursRow(
                                      weekday: weekday % 7,
                                      opensAt: '18:00',
                                      closesAt: '23:00',
                                    ),
                                  );
                            }),
                            onRemove: (index) => setState(() {
                              _week[weekday % 7]!.removeAt(index);
                              if (_week[weekday % 7]!.isEmpty) {
                                _week.remove(weekday % 7);
                              }
                            }),
                          ),
                      ],
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          _error!,
                          style: AppStyle.b2Regular.copyWith(
                            color: AppColors.textError,
                          ),
                        ),
                      ),
                    AppButton.primary(
                      onPressed: _saving ? () {} : _save,
                      text: _saving ? '…' : l10n.save,
                      style: AppStyle.b1Semibold,
                      boxShadow: const [],
                      padding: const EdgeInsets.symmetric(vertical: 12),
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

class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.weekday,
    required this.name,
    required this.rows,
    required this.closed,
    required this.closedLabel,
    required this.addLabel,
    required this.onClosedChanged,
    required this.onPick,
    required this.onAdd,
    required this.onRemove,
  });

  final int weekday;
  final String name;
  final List<BranchHoursRow> rows;
  final bool closed;
  final String closedLabel;
  final String addLabel;
  final ValueChanged<bool> onClosedChanged;
  final void Function(int index, bool opening) onPick;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    final open = rows.where((r) => !r.isClosed).toList();

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(name, style: AppStyle.b1Semibold),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Checkbox(
                      value: closed,
                      onChanged: (v) => onClosedChanged(v ?? false),
                    ),
                    Text(closedLabel, style: AppStyle.b2Regular),
                  ],
                ),
                if (!closed) ...[
                  for (var i = 0; i < open.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          _TimeBox(
                            text: open[i].opensAt,
                            onTap: () => onPick(i, true),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8),
                            child: Text('—'),
                          ),
                          _TimeBox(
                            text: open[i].closesAt,
                            onTap: () => onPick(i, false),
                          ),
                          IconButton(
                            onPressed: () => onRemove(i),
                            icon: const Icon(Icons.close, size: 18),
                            tooltip: null,
                          ),
                        ],
                      ),
                    ),
                  if (open.length < 3)
                    TextButton.icon(
                      onPressed: onAdd,
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(addLabel),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeBox extends StatelessWidget {
  const _TimeBox({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.backgroundSecondary,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.borderDefault),
        ),
        child: Text(text, style: AppStyle.b1Regular),
      ),
    );
  }
}
