import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
import '../utils/colors.dart';
import '../utils/glass_prefs.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// «Вид на этом устройстве»: выключатель размытия фона под стеклом.
///
/// Настройка живёт на устройстве, а не на боксе: один и тот же филиал
/// открывают и на новом планшете, и на старом POS-компьютере, и размытие
/// по силам только первому. Поэтому менять её может любой, кто открыл
/// раздел, — как «принтер этой кассы».
class GlassLookPanel extends StatelessWidget {
  const GlassLookPanel({super.key, this.prefs});

  /// Подменяется в тестах; по умолчанию — настройки этого устройства.
  final GlassPrefs? prefs;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final prefs = this.prefs ?? GlassPrefs.instance;

    return DsPanel(
      title: l10n.glassLookTitle,
      child: ListenableBuilder(
        listenable: prefs,
        builder: (context, _) => DsRow(
          onTap: () => prefs.setBlur(!prefs.blur),
          children: [
            const DsIconTile(icon: Icons.blur_on_outlined),
            const SizedBox(width: AppSpace.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.glassBlurSwitch,
                    style: AppStyle.labelSm.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    l10n.glassBlurHint,
                    style: AppStyle.paraXs.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s3),
            DsSwitch(
              value: prefs.blur,
              onChanged: prefs.setBlur,
              semanticLabel: l10n.glassBlurSwitch,
            ),
          ],
        ),
      ),
    );
  }
}
