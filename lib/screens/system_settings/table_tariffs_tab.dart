import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../screens/table_time/table_time_sheets.dart';
import '../../services/table_time_api_service.dart';
import 'shared/section_scaffold.dart';
import 'shared/settings_card.dart';
import 'shared/system_settings_section.dart';

/// «Время столов» в настройках: почём кафе продаёт час.
///
/// Правила цены жили во вкладке «Время столов», вместе с самими столами.
/// Столы переехали на план зала — там им и место, — а цена часа осталась
/// тем, чем была: настройкой кафе, как процент за обслуживание и зона
/// доставки. Отсюда её и заводят в первый раз, когда столов, продающихся
/// часами, ещё нет ни одного.
class TableTariffsTab extends StatelessWidget {
  const TableTariffsTab({
    super.key,
    required this.onSectionSelected,
    required this.visibleSections,
    this.api,
  });

  final ValueChanged<SystemSettingsSection> onSectionSelected;
  final List<SystemSettingsSection> visibleSections;
  final TableTimeApiService? api;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return SystemSettingsSectionScaffold(
      selected: SystemSettingsSection.tableTariffs,
      onSectionSelected: onSectionSelected,
      visibleSections: visibleSections,
      // Без своей белой коробки: правила стоят в карточке раздела.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SettingsGroupHead(title: l10n.ttTariffs, hint: l10n.ttTariffsHint),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: TableTariffsSheet(
              api: api ?? TableTimeApiService.instance,
              inDrawer: false,
            ),
          ),
        ],
      ),
    );
  }
}
