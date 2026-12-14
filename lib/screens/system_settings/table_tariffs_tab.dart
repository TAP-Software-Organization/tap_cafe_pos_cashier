import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../screens/table_time/table_time_sheets.dart';
import '../../services/table_time_api_service.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import 'shared/system_settings_section.dart';
import 'shared/system_settings_section_switcher.dart';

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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SystemSettingsSectionSwitcher(
                selected: SystemSettingsSection.tableTariffs,
                onSelected: onSectionSelected,
                visibleSections: visibleSections,
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.cardBackground,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.borderDefault),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l10n.ttTariffs, style: AppStyle.h4Semibold),
                    const SizedBox(height: 4),
                    Text(
                      l10n.ttTariffsHint,
                      style: AppStyle.paraXs.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    TableTariffsSheet(
                      api: api ?? TableTimeApiService.instance,
                      inDrawer: false,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
