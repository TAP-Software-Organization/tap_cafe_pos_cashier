import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_l10n.dart';
import '../../l10n/role_names.dart';
import '../../models/report_json.dart';
import '../../models/report_period.dart';
import '../../providers/language_provider.dart';
import '../../services/reports_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/glass_text_field.dart';
import 'order_journal_labels.dart';
import 'report_kit.dart';

/// «Журнал» — the cabinet's JournalReport: who opened, took the money,
/// closed, cancelled. Filters: the period above, the staff member, the kind of
/// action, the order number.
class JournalReport extends StatefulWidget {
  const JournalReport({
    super.key,
    required this.api,
    required this.period,
    required this.reloadKey,
  });

  final ReportsApiService api;
  final ReportPeriod period;
  final Object reloadKey;

  @override
  State<JournalReport> createState() => _JournalReportState();
}

class _JournalReportState extends State<JournalReport> {
  String _userId = '';
  String _action = '';
  String _orderNumber = '';
  final _number = TextEditingController();
  Timer? _debounce;

  /// The staff seen in the journal for the period — the filter's choices.
  /// Kept from the last unfiltered answer, so picking one person does not
  /// shrink the list to that person.
  List<ReportJson> _staff = const [];

  @override
  void dispose() {
    _debounce?.cancel();
    _number.dispose();
    super.dispose();
  }

  Map<String, String> get _query => {
    ...widget.period.query,
    if (_userId.isNotEmpty) 'userId': _userId,
    if (_action.isNotEmpty) 'action': _action,
    if (_orderNumber.isNotEmpty) 'orderNumber': _orderNumber,
  };

  Future<ReportJson> _load() async {
    final d = await widget.api.fetchPeriodReport('events', query: _query);
    final staff = d.l('staff');
    if (staff.isNotEmpty || _userId.isEmpty) {
      if (mounted) setState(() => _staff = staff);
    }
    return d;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpace.s3,
          runSpacing: AppSpace.s3,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            SizedBox(
              width: 240,
              child: DsPickerField<String>(
                label: l10n.rpStaffMember,
                hint: l10n.rpAllStaff,
                selected: _userId,
                options: [
                  DsPickerOption(value: '', label: l10n.rpAllStaff),
                  for (final s in _staff)
                    DsPickerOption(
                      value: s.s('id') ?? '',
                      label: s.s('name') ?? s.s('id') ?? '',
                      // The role under the name (box 1.1.28; none before).
                      caption: _roleCaption(context, s),
                    ),
                ],
                onSelected: (v) => setState(() => _userId = v),
              ),
            ),
            SizedBox(
              width: 260,
              child: DsPickerField<String>(
                label: l10n.rpAction,
                hint: l10n.rpAllActions,
                selected: _action,
                options: [
                  DsPickerOption(value: '', label: l10n.rpAllActions),
                  for (final (key, label) in journalActionGroups(lang))
                    DsPickerOption(value: key, label: label),
                ],
                onSelected: (v) => setState(() => _action = v),
              ),
            ),
            SizedBox(
              width: 160,
              // Своя цифровая панель вместо системной клавиатуры.
              child: GlassTextField(
                label: l10n.rpOrderNumber,
                controller: _number,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (text) {
                  // Asked once typing stops, not on every key.
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 400), () {
                    if (mounted) setState(() => _orderNumber = text.trim());
                  });
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        ReportLoader(
          reloadKey: Object.hash(
            widget.reloadKey,
            _userId,
            _action,
            _orderNumber,
          ),
          load: _load,
          builder: (context, d) => _JournalTable(d, lang: lang),
        ),
      ],
    );
  }
}

class _JournalTable extends StatelessWidget {
  const _JournalTable(this.d, {required this.lang});

  final ReportJson d;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final events = d.l('events');
    String who(ReportJson r) =>
        r.s('actorName') ?? (r.s('device') == 'guest' ? l10n.rpGuest : '—');

    return RpPanel(
      title: l10n.rpJournalTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RpTable(
            empty: l10n.rpNothingRecorded,
            columns: [
              RpCol(l10n.rpTime, flex: 2),
              RpCol(l10n.rpOrder, flex: 1),
              RpCol(l10n.rpAction, flex: 3),
              RpCol(l10n.rpStaffMember, flex: 3),
              RpCol(l10n.rpAmount, numeric: true),
              RpCol(l10n.rpDetails, flex: 4),
            ],
            rows: [
              for (final r in events)
                [
                  rpWhen(r.at('at')),
                  r.has('orderNumber')
                      ? RpStrong('#${r.i('orderNumber')}')
                      : '—',
                  RpTwoLine(
                    journalActionLabel(r.s('action') ?? '', lang),
                    null,
                    bold: true,
                  ),
                  RpTwoLine(
                    who(r),
                    [r.s('actorRole'), journalDeviceLabel(r.s('device'), lang)]
                        .whereType<String>()
                        .where((s) => s.isNotEmpty)
                        .join(' · '),
                  ),
                  r.has('amount')
                      ? RpTwoLine(
                          rpMoney(r.n('amount')),
                          journalMethodOf(r['details'], lang),
                        )
                      : '—',
                  Text(
                    journalDetailsText(r['details'], lang).isEmpty
                        ? '—'
                        : journalDetailsText(r['details'], lang),
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
            ],
          ),
          if (d['truncated'] == true)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s3),
              child: Text(
                l10n.rpJournalTruncated,
                style: AppStyle.paraXs.copyWith(color: AppColors.textTertiary),
              ),
            ),
        ],
      ),
    );
  }
}

String? _roleCaption(BuildContext context, ReportJson s) {
  final r = staffRolesLabel(context, rolesFromJson(s['roles']));
  return r.isEmpty ? null : r;
}
