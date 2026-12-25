import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
import '../screens/system_settings/shared/settings_card.dart';
import '../utils/glass_prefs.dart';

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

    // Без белой панели: строка-выключатель в карточке раздела, как на
    // остальных вкладках настроек. Касание по строке переключает так же,
    // как сам выключатель.
    return SettingsPanel(
      title: l10n.glassLookTitle,
      child: ListenableBuilder(
        listenable: prefs,
        builder: (context, _) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => prefs.setBlur(!prefs.blur),
          child: SettingsSwitch(
            label: l10n.glassBlurSwitch,
            hint: l10n.glassBlurHint,
            value: prefs.blur,
            onChanged: prefs.setBlur,
          ),
        ),
      ),
    );
  }
}
