import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/app_localizations.dart';
import '../../models/report_shift.dart';
import '../../utils/colors.dart';
import '../../utils/money.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';

/// «Выбрать…» — which shifts the reports cover.
///
/// Several can be ticked: two shifts of one day added together are that
/// day, and a manager comparing the day shift with the evening one wants
/// them side by side. Returns null when the panel is closed without a
/// change, and never returns an empty list — a report of no shifts is not a
/// report.
Future<List<ReportShift>?> pickShifts(
  BuildContext context, {
  required List<ReportShift> shifts,
  required List<ReportShift> selected,
}) {
  return showDsDrawer<List<ReportShift>>(
    context: context,
    builder: (sheetContext) => _ShiftPicker(shifts: shifts, selected: selected),
  );
}

class _ShiftPicker extends StatefulWidget {
  const _ShiftPicker({required this.shifts, required this.selected});

  final List<ReportShift> shifts;
  final List<ReportShift> selected;

  @override
  State<_ShiftPicker> createState() => _ShiftPickerState();
}

class _ShiftPickerState extends State<_ShiftPicker> {
  late final _ticked = {...widget.selected.map((s) => s.id)};

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return DsDrawerSheet(
      title: l10n.rpPickShifts,
      subtitle: l10n.rpPickShiftsHint,
      onClose: () => Navigator.of(context).pop(),
      footer: DsButton(
        label: l10n.rpHoursApply,
        variant: DsButtonVariant.primary,
        // Nothing ticked is not a period: the button waits rather than
        // sending the reports off to show nothing.
        onPressed: _ticked.isEmpty
            ? null
            : () => Navigator.of(context).pop([
                for (final s in widget.shifts)
                  if (_ticked.contains(s.id)) s,
              ]),
      ),
      child: widget.shifts.isEmpty
          ? _Empty(l10n)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final s in widget.shifts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpace.s2),
                    child: _ShiftRow(
                      shift: s,
                      ticked: _ticked.contains(s.id),
                      onTap: () => setState(
                        () => _ticked.contains(s.id)
                            ? _ticked.remove(s.id)
                            : _ticked.add(s.id),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.l10n);

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(l10n.rpNoShifts, style: AppStyle.labelMd),
        const SizedBox(height: AppSpace.s2),
        Text(
          l10n.rpNoShiftsHint,
          style: AppStyle.paraSm.copyWith(color: AppColors.textTertiary),
        ),
      ],
    );
  }
}

class _ShiftRow extends StatelessWidget {
  const _ShiftRow({
    required this.shift,
    required this.ticked,
    required this.onTap,
  });

  final ReportShift shift;
  final bool ticked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return DsRow(
      onTap: onTap,
      children: [
        GlassGlyph.of(
          ticked ? Icons.check_box : Icons.check_box_outline_blank,
          size: 20,
          color: ticked ? AppColors.textBrand : AppColors.textFaint,
        ),
        const SizedBox(width: AppSpace.s3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(shiftWhen(shift), style: AppStyle.labelSm),
              if (shift.who != null)
                Text(
                  shift.who!,
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: AppSpace.s2),
        _Mark(shift, l10n),
      ],
    );
  }
}

/// Whether the money came out even, in as few words as it takes: nothing for
/// a shift nobody counted, the difference when there is one.
class _Mark extends StatelessWidget {
  const _Mark(this.shift, this.l10n);

  final ReportShift shift;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    if (shift.isOpen) {
      return DsBadge(label: l10n.rpShiftRunning, tone: DsTone.success);
    }
    final even = shift.evenMoney;
    if (even == null) return const SizedBox.shrink();
    if (even) {
      return Text(
        l10n.rpShiftEven,
        style: AppStyle.paraXs.copyWith(color: AppColors.textSuccess),
      );
    }
    final d = shift.difference ?? 0;
    return Text(
      '${d > 0 ? '+' : ''}${Money.format(d)}',
      style: AppStyle.paraXs.copyWith(
        color: d < 0 ? AppColors.textError : AppColors.textWarning,
      ),
    );
  }
}

/// `20.12 21:00 → 21.12 01:30`, or `21.12 09:00 → …` while it runs. The day
/// of the close is left out when it is the same day — a shift that opened
/// and closed on one date reads as hours, which is how people say it.
String shiftWhen(ReportShift s) {
  String d(DateTime t) =>
      '${t.day.toString().padLeft(2, '0')}.${t.month.toString().padLeft(2, '0')}';
  String t(DateTime x) =>
      '${x.hour.toString().padLeft(2, '0')}:${x.minute.toString().padLeft(2, '0')}';
  final open = '${d(s.openedAt)} ${t(s.openedAt)}';
  final close = s.closedAt;
  // Тире, не стрелка: стрелки в шрифте кассы нет.
  if (close == null) return '$open – …';
  final sameDay =
      close.year == s.openedAt.year &&
      close.month == s.openedAt.month &&
      close.day == s.openedAt.day;
  return '$open – ${sameDay ? '' : '${d(close)} '}${t(close)}';
}
