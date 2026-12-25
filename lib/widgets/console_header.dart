import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/dashboard_tab.dart';
import '../providers/language_provider.dart';
import '../services/sync_api_service.dart';
import '../utils/colors.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'console_sidebar.dart';
import 'ds/ds.dart';
import 'shift_status_chip.dart';
import 'sync_status_chip.dart';
import 'till_cash_sheet.dart';

/// Верхняя полоса раздела, 60 px: заголовок и подзаголовок слева; справа
/// касса, смена, язык, корзина, связь с сервером и часы.
///
/// Своей заливки у полосы нет — она лежит прямо на сиянии.
class ConsoleHeader extends StatelessWidget {
  const ConsoleHeader({
    super.key,
    required this.tab,
    this.onLanguageChanged,
    this.basketCount,
    this.onBasketPressed,
    this.syncApi,
  });

  final DashboardTab tab;
  final VoidCallback? onLanguageChanged;

  /// Подменяется в тестах, чтобы полоса не ходила в сеть.
  final SyncApiService? syncApi;

  /// Null hides the basket button entirely — cashiers who cannot create orders
  /// have nothing to put in it.
  final int? basketCount;
  final VoidCallback? onBasketPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppLayout.headerHeight,
      child: LayoutBuilder(
        builder: (context, box) {
          // На узком экране с раскрытой шторкой всё в ряд не входит.
          // Уходит то, без чего работать можно: сначала часы, потом
          // подзаголовок. Кнопки остаются всегда.
          final showClock = box.maxWidth >= 860;
          final showSubtitle = box.maxWidth >= 720;

          final actions = ConsoleStatusActions(
            onLanguageChanged: onLanguageChanged,
            basketCount: basketCount,
            onBasketPressed: onBasketPressed,
            showClock: showClock,
            syncApi: syncApi,
          );

          return Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppLayout.screenPad,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: ConsoleTabInfo.labelFor(context, tab),
                          style: AppStyle.title.copyWith(color: AppColors.ink),
                        ),
                        if (showSubtitle) ...[
                          const WidgetSpan(child: SizedBox(width: 14)),
                          TextSpan(
                            text: ConsoleTabInfo.subtitleFor(context, tab),
                            style: AppStyle.label.copyWith(
                              color: AppColors.ink2,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 12),
                // Не шире половины полосы с запасом: если подписи на
                // туркменском окажутся длиннее, ряд прокрутится, а не
                // переполнится.
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: box.maxWidth * 0.78),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    reverse: true,
                    clipBehavior: Clip.none,
                    child: actions,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Правая часть верхней полосы: касса, смена, язык, корзина, связь с
/// сервером, часы.
///
/// Отдельным виджетом, чтобы экран со своей верхней полосой (`GlassTopBar`
/// с собственным заголовком — «Заказы», экран заказа) показывал справа то
/// же самое, что и разделы: `GlassTopBar(actions: [ConsoleStatusActions()])`.
class ConsoleStatusActions extends StatelessWidget {
  const ConsoleStatusActions({
    super.key,
    this.onLanguageChanged,
    this.basketCount,
    this.onBasketPressed,
    this.showClock = true,
    this.showLanguage = true,
    this.syncApi,
  });

  final VoidCallback? onLanguageChanged;

  /// Null — кнопки корзины нет.
  final int? basketCount;
  final VoidCallback? onBasketPressed;
  final bool showClock;
  final bool showLanguage;

  /// Подменяется в тестах, чтобы полоса не ходила в сеть.
  final SyncApiService? syncApi;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // «Касса»: расход и аванс — только с accounting.till_cash и при
        // открытой смене; иначе её нет вовсе, и место не занято.
        const TillCashButton(),
        const ShiftStatusChip(),
        if (showLanguage) ...[
          const SizedBox(width: 10),
          _LanguageButton(onChanged: onLanguageChanged),
        ],
        if (basketCount != null) ...[
          const SizedBox(width: 6),
          DsIconButton(
            icon: Icons.shopping_basket_outlined,
            color: AppColors.ink,
            onPressed: onBasketPressed,
            badgeCount: basketCount,
          ),
        ],
        // Whether the box is still talking to the server it syncs to. A box
        // keeps taking orders with the link down, so nothing on the till
        // ever looked wrong and a cafe could run all evening while the
        // website heard about none of it.
        //
        // Адрес сервера жил и здесь — плашкой с ip. Он никуда не делся:
        // «Системные настройки» → «Адрес сервера».
        const SizedBox(width: 14),
        SyncStatusChip(api: syncApi),
        if (showClock) ...[const SizedBox(width: 12), const GlassClock()],
      ],
    );
  }
}

/// One button that says which language the console is in, and steps to the
/// next one when pressed: TK → RU → EN → TK.
///
/// It was a three-way segment. Three fixed targets cost the width of two
/// labels that are never the answer, and the segment's Turkmen item sent a
/// code the provider does not use — pressing TK did nothing at all.
class _LanguageButton extends StatelessWidget {
  const _LanguageButton({this.onChanged});

  final VoidCallback? onChanged;

  /// The provider speaks `tm`; every locale file and every other app says
  /// `TK`, so that is what the button shows.
  static String _label(String lang) => lang == 'tm' ? 'TK' : lang.toUpperCase();

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageProvider>(
      builder: (context, provider, _) {
        return DsButton(
          label: _label(provider.lang),
          icon: Icons.language,
          // The same height as the shift button it stands next to: two
          // heights read as two rows of controls in a header that has one.
          size: DsButtonSize.sm,
          onPressed: () {
            provider.cycleLanguage();
            onChanged?.call();
          },
        );
      },
    );
  }
}
