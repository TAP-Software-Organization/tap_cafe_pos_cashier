import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
import '../models/models.dart';
import '../providers/language_provider.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';
import 'glass_order_parts.dart';
import 'side_scroll.dart';

/// The row of category pills above the menu grid.
///
/// Полоса лежит боком, а мышь крутится вертикально — и этих двух фактов
/// хватило, чтобы на кассе под Windows разделы нельзя было пролистать вовсе.
/// Колесо шлёт вертикальный сдвиг, горизонтальная прокрутка берёт из события
/// только горизонтальный, и полоса на колесо не отзывалась ничем. Здесь
/// вертикальное колесо переводится в ход полосы, а мышью её можно просто
/// тащить: на планшете это делают пальцем, а на кассе пальца нет.
class CategoryNavBar extends StatefulWidget {
  const CategoryNavBar({
    super.key,
    this.selectedCategoryId,
    required this.categories,
    required this.onCategorySelected,
    this.compact = false,
    this.glass = false,
    this.page = 0,
    this.pages,
    this.onPage,
    this.onSearch,
  });

  /// Лупа в ряду вкладок «Стекла», между разделами и листанием: открывает
  /// поиск блюда. Null — лупы нет.
  final VoidCallback? onSearch;

  /// Страница сетки блюд выбранного раздела (с нуля) и сколько их всего.
  /// Только в режиме [glass]; без [pages] листания в ряду нет.
  final int page;
  final int? pages;
  final ValueChanged<int>? onPage;

  /// Ряд вкладок «Стекла»: таблетки 48 px, выбранная чёрная; не вошедшие
  /// разделы уходят в «Ещё». Боковой прокрутки нет.
  final bool glass;

  /// Плотная полоса: ниже ростом и теснее, для экрана быстрого заказа.
  final bool compact;

  final int? selectedCategoryId;
  final List<Category> categories;
  final ValueChanged<int?> onCategorySelected;

  @override
  State<CategoryNavBar> createState() => _CategoryNavBarState();
}

class _CategoryNavBarState extends State<CategoryNavBar> {
  /// По ключу на раздел: по нему полосу и подводят к выбранному.
  final Map<int, GlobalKey> _chips = <int, GlobalKey>{};

  @override
  void didUpdateWidget(CategoryNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedCategoryId != widget.selectedCategoryId) {
      _showSelected();
    }
  }

  /// Подвести полосу к выбранному разделу.
  ///
  /// Раздел выбирают не только нажатием по полосе: прокрутка самой сетки
  /// блюд доходит до следующего раздела и отмечает его здесь. Полоса при
  /// этом стояла на месте, и подсветка уезжала за край — кассир видел
  /// полосу, на которой не выбрано ничего.
  void _showSelected() {
    final id = _selectedId();
    if (id == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _chips[id]?.currentContext;
      if (!mounted || context == null) return;
      Scrollable.ensureVisible(
        context,
        // Серединой, а не краем: у края не видно, что дальше есть ещё.
        alignment: 0.5,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  /// Какой раздел подсвечен. Ничего не выбрано — значит показан первый.
  int? _selectedId() {
    final chosen = widget.selectedCategoryId;
    if (chosen != null) return chosen;
    return widget.categories.isEmpty ? null : widget.categories.first.id;
  }

  @override
  Widget build(BuildContext context) {
    final categories = widget.categories;
    final compact = widget.compact;
    final selected = _selectedId();

    if (widget.glass) {
      final lang = LanguageProvider.instance.lang;
      if (categories.isEmpty || selected == null) {
        return const SizedBox(height: AppLayout.control);
      }
      final l10n = l10nOf(context);
      final tabs = GlassTabs<int>(
        value: selected,
        moreLabel: l10n.glassMore,
        blur: false,
        onChanged: (id) => widget.onCategorySelected(id),
        tabs: [
          for (final category in categories)
            GlassTab<int>(
              value: category.id,
              label: category.getNameForLang(lang),
              // Акция раздела — вторым текстом вкладки, как раньше в фишке.
              count: category.sectionOffers.isEmpty
                  ? null
                  : category.sectionOffers.first.label(lang),
            ),
        ],
      );
      final pages = widget.pages;
      final search = widget.onSearch == null
          ? null
          : GlassIconButton(
              key: const ValueKey('order-glass-search'),
              icon: Icons.search,
              tooltip: l10n.orderTilesSearch,
              blur: false,
              onPressed: widget.onSearch,
            );
      if (pages == null && search == null) return tabs;
      return Row(
        children: [
          Expanded(child: tabs),
          const SizedBox(width: AppSpace.g2),
          ?search,
          if (search != null && pages != null)
            const SizedBox(width: AppSpace.g2),
          if (pages != null)
            GlassPager(
            page: widget.page.clamp(0, pages - 1),
            pages: pages,
            onPage: (p) => widget.onPage?.call(p),
            prevLabel: l10n.orderGlassPagePrev,
            nextLabel: l10n.orderGlassPageNext,
          ),
        ],
      );
    }

    return SideScroll(
      builder: (context, controller) => SingleChildScrollView(
        controller: controller,
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? AppSpace.s3 : AppSpace.s6,
          vertical: compact ? AppSpace.s2 : AppSpace.s4,
        ),
        child: Row(
          children: [
            for (var i = 0; i < categories.length; i++)
              Padding(
                key: _chips.putIfAbsent(categories[i].id, GlobalKey.new),
                padding: EdgeInsets.only(
                  right: i < categories.length - 1
                      ? (compact ? AppSpace.s1 : AppSpace.s2)
                      : 0,
                ),
                child: DsChoiceChip(
                  label: categories[i].getNameForLang(
                    LanguageProvider.instance.lang,
                  ),
                  selected: selected == categories[i].id,
                  count: categories[i].products.length,
                  offer: categories[i].sectionOffers.isEmpty
                      ? null
                      : categories[i].sectionOffers.first.label(
                          LanguageProvider.instance.lang,
                        ),
                  compact: compact,
                  onTap: () => widget.onCategorySelected(categories[i].id),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
