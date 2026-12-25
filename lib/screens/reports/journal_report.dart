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
import '../../utils/money.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import '../../widgets/glass_text_field.dart';
import 'order_journal_labels.dart';
import 'report_glass.dart';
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
    final staffName = _staff
        .where((s) => (s.s('id') ?? '') == _userId)
        .map((s) => s.s('name') ?? s.s('id') ?? '')
        .firstOrNull;
    final actionName = journalActionGroups(
      lang,
    ).where((g) => g.$1 == _action).map((g) => g.$2).firstOrNull;
    return RgFill(
      minFill: 320,
      children: [
        // Фильтры таблетками, как на макете: сотрудник, действие, номер
        // заказа. Значения и запросы прежние.
        SizedBox(
          height: 56,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 110,
                child: RgPick<String>(
                  key: const ValueKey('journal-staff'),
                  label: l10n.rpStaffMember,
                  value: _userId.isEmpty
                      ? l10n.rpAllStaff
                      : (staffName ?? l10n.rpAllStaff),
                  selected: _userId,
                  options: [
                    RgPickOption('', l10n.rpAllStaff),
                    for (final s in _staff)
                      RgPickOption(
                        s.s('id') ?? '',
                        s.s('name') ?? s.s('id') ?? '',
                        // The role under the name (box 1.1.28; none before).
                        caption: _roleCaption(context, s),
                      ),
                  ],
                  onSelected: (v) => setState(() => _userId = v),
                ),
              ),
              const SizedBox(width: AppSpace.g3),
              Expanded(
                flex: 130,
                child: RgPick<String>(
                  key: const ValueKey('journal-action'),
                  label: l10n.rpAction,
                  value: actionName ?? l10n.rpAllActions,
                  selected: _action,
                  options: [
                    RgPickOption('', l10n.rpAllActions),
                    for (final (key, label) in journalActionGroups(lang))
                      RgPickOption(key, label),
                  ],
                  onSelected: (v) => setState(() => _action = v),
                ),
              ),
              const SizedBox(width: AppSpace.g3),
              Expanded(
                flex: 80,
                // Своя цифровая панель вместо системной клавиатуры.
                child: GlassTextField(
                  key: const ValueKey('journal-number'),
                  controller: _number,
                  hintText: l10n.rpOrderNumber,
                  keyboardLabel: l10n.rpOrderNumber,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  radius: AppRadius.tile,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 18,
                  ),
                  prefixIcon: const Padding(
                    padding: EdgeInsets.only(left: 18, right: 10),
                    child: GlassGlyph.of(
                      Icons.search,
                      size: 20,
                      color: AppColors.ink3,
                    ),
                  ),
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
        ),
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

String _two(int n) => n.toString().padLeft(2, '0');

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
    String role(ReportJson r) => [
      r.s('actorRole'),
      journalDeviceLabel(r.s('device'), lang),
    ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');
    // На экране роль — словом («Официант»), и устройство рядом только
    // тогда, когда оно не повторяет роль. На лист идёт [role], как было.
    String screenRole(ReportJson r) {
      final raw = r.s('actorRole');
      final name = raw == null || raw.isEmpty
          ? null
          : localizedRoleName(context, raw);
      final device = journalDeviceLabel(r.s('device'), lang);
      final same =
          device.toLowerCase() == raw?.toLowerCase() ||
          device.toLowerCase() == name?.toLowerCase();
      return [
        name,
        if (!same) device,
      ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');
    }

    String details(ReportJson r) => journalDetailsText(r['details'], lang);
    // На экране суммы в подробностях — тем же форматом, что остальные
    // суммы кассы; лист печатается как прежде.
    String shown(ReportJson r) =>
        journalDetailsText(r['details'], lang, money: Money.amount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Лист журнала — прежняя таблица, вся, а не видимые строки.
        RpPaperOnly(
          child: RpPanel(
            title: l10n.rpJournalTitle,
            child: RpTable(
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
                    RpTwoLine(who(r), role(r)),
                    r.has('amount')
                        ? RpTwoLine(
                            rpPaperMoney(r.n('amount')),
                            journalMethodOf(r['details'], lang),
                          )
                        : '—',
                    Text(details(r).isEmpty ? '—' : details(r)),
                  ],
              ],
            ),
          ),
        ),
        Expanded(
          child: RgCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: RgTable(
                    empty: l10n.rpNothingRecorded,
                    rowHeight: 57,
                    headHeight: 22,
                    gap: 12,
                    minFlexWidth: 150,
                    columns: [
                      RgCol(l10n.rpTime, width: 60),
                      RgCol(l10n.rpOrder, width: 74),
                      RgCol(l10n.rpAction, width: 196),
                      RgCol(l10n.rpStaffMember, width: 150),
                      RgCol(l10n.rpAmount, width: 92, right: true),
                      RgCol(l10n.rpDetails),
                    ],
                    rows: [
                      for (final r in events)
                        RgRow([
                          () {
                            final at = r.at('at');
                            return at == null
                                ? const RgDash()
                                : RgTwo(
                                    '${_two(at.hour)}:${_two(at.minute)}',
                                    rpDayMonth(at),
                                    weight: rgW8,
                                  );
                          }(),
                          r.has('orderNumber')
                              ? RgNum(
                                  '№ ${r.i('orderNumber')}',
                                  weight: rgW8,
                                  right: false,
                                )
                              : const RgNum(
                                  '—',
                                  weight: rgW6,
                                  color: AppColors.ink3,
                                  right: false,
                                ),
                          RgText(
                            journalActionLabel(r.s('action') ?? '', lang),
                            weight: rgW8,
                          ),
                          RgTwo(who(r), screenRole(r)),
                          r.has('amount')
                              ? Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    RgNum(
                                      rpMoney(r.n('amount')),
                                      weight: rgW8,
                                      lh: 19,
                                    ),
                                    if (journalMethodOf(
                                      r['details'],
                                      lang,
                                    ).isNotEmpty)
                                      RgText(
                                        journalMethodOf(r['details'], lang),
                                        size: 13,
                                        weight: rgW6,
                                        color: AppColors.ink3,
                                        lh: 16,
                                      ),
                                  ],
                                )
                              : const RgDash(),
                          RgText(
                            shown(r).isEmpty ? '—' : shown(r),
                            size: 13,
                            weight: rgW6,
                            color: shown(r).isEmpty
                                ? AppColors.ink3
                                : AppColors.ink2,
                            lh: 17,
                            maxLines: 2,
                          ),
                        ]),
                    ],
                  ),
                ),
                if (d['truncated'] == true)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, AppSpace.g3, 6, 0),
                    child: RgText(
                      l10n.rpJournalTruncated,
                      size: 13,
                      weight: rgW6,
                      color: AppColors.ink3,
                      maxLines: 2,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

String? _roleCaption(BuildContext context, ReportJson s) {
  final r = staffRolesLabel(context, rolesFromJson(s['roles']));
  return r.isEmpty ? null : r;
}
