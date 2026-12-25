import '../../widgets/ds/ds.dart';
import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../services/settings_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/glass_layout.dart';
import '../../utils/tokens.dart';
import '../../widgets/glass_section_scaffold.dart';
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
    final loading = _loading || state == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SystemSettingsTabHead(
          selected: SystemSettingsSection.openingHours,
          onSelected: widget.onSectionSelected,
          visibleSections: widget.visibleSections,
        ),
        Expanded(
          child: SettingsTabBody(
            loading: loading,
            actions: [
              if (!loading)
                GlassSectionAction(
                  label: _saving ? '…' : l10n.save,
                  icon: Icons.check,
                  // Единственное красное на экране.
                  tone: GlassTileTone.primary,
                  onPressed: _saving ? null : _save,
                ),
            ],
            children: loading
                ? const []
                : [
                    SettingsGroupHead(
                      title: l10n.openingHoursTab,
                      hint: l10n.hoursHint,
                    ),
                    // What the server itself makes of the week, so a manager
                    // can see the answer rather than work it out from seven
                    // rows of times.
                    Padding(
                      padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: GlassChip(
                          label: _week.isEmpty
                              ? l10n.hoursNotSet
                              : state.isOpen
                              ? l10n.hoursOpenNow(state.closesAt ?? '—')
                              : l10n.hoursClosedNow(state.opensAt ?? '—'),
                          kind: state.isOpen
                              ? GlassChipKind.ok
                              : GlassChipKind.soft,
                        ),
                      ),
                    ),
                    for (var weekday = 1; weekday <= 7; weekday++)
                      _DayRow(
                        weekday: weekday % 7,
                        name: _weekdayName(context, weekday % 7),
                        rows: _week[weekday % 7] ?? const [],
                        closed: _isClosed(weekday % 7),
                        closedLabel: l10n.hoursClosedDay,
                        addLabel: l10n.hoursAddRange,
                        last: weekday == 7,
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
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
                        child: SettingsNote(_error!, color: AppColors.tintInk),
                      ),
                  ],
          ),
        ),
      ],
    );
  }
}

/// День недели одной строкой: название, «Выходной», интервалы и «Ещё
/// интервал». Строки делит волосок.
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
    this.last = false,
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
  final bool last;

  @override
  Widget build(BuildContext context) {
    final open = rows.where((r) => !r.isClosed).toList();
    final narrow = GlassLayout.of(context).narrow;

    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: AppColors.hair)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: narrow ? 104 : 130,
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppStyle.body.copyWith(
                fontWeight: FontWeight.w700,
                color: closed ? AppColors.ink3 : AppColors.ink,
              ),
            ),
          ),
          // Галочка «Выходной»: зона нажатия — вся подпись.
          InkWell(
            onTap: () => onClosedChanged(!closed),
            borderRadius: BorderRadius.circular(AppRadius.inner),
            child: SizedBox(
              height: AppLayout.touchMin,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Checkbox(
                    value: closed,
                    activeColor: AppColors.selected,
                    onChanged: (v) => onClosedChanged(v ?? false),
                  ),
                  Text(
                    closedLabel,
                    style: AppStyle.label.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink2,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: closed
                ? const SizedBox.shrink()
                : Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (var i = 0; i < open.length; i++)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _TimeBox(
                              text: open[i].opensAt,
                              onTap: () => onPick(i, true),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6),
                              child: Text(
                                '—',
                                style: TextStyle(color: AppColors.ink3),
                              ),
                            ),
                            _TimeBox(
                              text: open[i].closesAt,
                              onTap: () => onPick(i, false),
                            ),
                            IconButton(
                              onPressed: () => onRemove(i),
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
                      if (open.length < 3)
                        GlassPill(
                          label: addLabel,
                          icon: Icons.add,
                          tone: GlassPillTone.strong,
                          height: AppLayout.touchMin,
                          horizontalPadding: 14,
                          blur: false,
                          onPressed: onAdd,
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Время интервала: мягкая коробка, по касанию — выбор времени.
class _TimeBox extends StatelessWidget {
  const _TimeBox({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.soft,
      borderRadius: BorderRadius.circular(AppRadius.inner),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.inner),
        child: Container(
          height: AppLayout.touchMin,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          child: Text(
            text,
            style: AppStyle.body.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}
