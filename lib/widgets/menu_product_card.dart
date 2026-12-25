import 'package:tap_console/l10n/app_l10n.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../utils/menu_grid.dart';

import '../config/api_config.dart';
import '../models/models.dart';
import '../providers/language_provider.dart';
import '../utils/colors.dart';
import '../utils/menu_id_registry.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';
import 'dish_photo_placeholder.dart';
import '../utils/photo_decode.dart';

/// One dish at the till — the guest tablet's card, 268 tall and photo first.
///
/// The look is shared on purpose: a cashier taking an order over the phone and
/// a guest at the table are reading the same menu, and two different-looking
/// menus is how a price ends up quoted wrong.
///
/// The *behaviour* is not shared. On the tablet «+» always opens the sheet,
/// because a guest has extras to choose and nothing is urgent. At the till a
/// plain dish adds on one tap — the cashier is holding a queue, and a dish
/// with nothing to configure has nothing to confirm. Only a dish with extras
/// or a combo opens the sheet.
class MenuProductCard extends StatelessWidget {
  const MenuProductCard({
    super.key,
    required this.product,
    this.quantity = 0,
    required this.onAdd,
    this.onRemove,
    this.onDecrement,
    this.onIncrement,
    this.onCardTap,
    this.metrics = MenuGrid.regular,
    this.glass = false,
  });

  /// Плитка «Стекла» для экрана заказа: маленький снимок 52 px, имя в две
  /// строки, цена внизу справа, число в чеке — красным кружком. Поведение
  /// то же, что у карточки: снимок открывает описание, остальное кладёт
  /// блюдо в чек; «−» живёт в чеке, а не на плитке.
  final bool glass;

  /// Высота плитки «Стекла» на макете `GlassOrder` (окно 1366×768). Сама
  /// плитка высоту не держит: сетка делит свою высоту на [glassRows] рядов.
  static const double glassTileHeight = 152;

  /// Рядов на странице сетки «Стекла» — как на макете.
  static const int glassRows = 4;

  /// Рядов на странице в этом окне: четыре, а на окне ниже 700 px — меньше,
  /// чтобы плитка не стала ниже своего содержимого (около 130 px).
  static int glassRowsFor(BuildContext context) {
    // Над сеткой — верхняя полоса и ряд вкладок, под ней — поле экрана.
    final grid = MediaQuery.sizeOf(context).height - 130;
    return ((grid + 10) ~/ 140).clamp(1, glassRows);
  }

  final Product product;

  /// How many of this dish are already in the basket.
  final int quantity;

  final VoidCallback onAdd;
  final VoidCallback? onRemove;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;
  final void Function(Product)? onCardTap;

  /// Размер карточки: витрина или плотная сетка быстрого заказа.
  final MenuGrid metrics;

  /// Whether this card has to be opened before the dish can be sold.
  ///
  /// A size, or a combo's slots — both required, and the backend refuses the
  /// line without them. Extras used to be on this list too, which meant the
  /// plus opened the drawer on every coffee that offered oat milk: a second
  /// tap on a line that had a perfectly good default of none.
  bool get _needsOptions => product.variants.isNotEmpty || _isCombo;

  /// Combos are their own catalog entries with slots to fill. Extras are a
  /// different thing entirely — reading them as "combo" put the badge on
  /// every coffee that offered oat milk.
  bool get _isCombo => MenuIdRegistry.instance.isComboProduct(product.id);

  void _open() {
    final tap = onCardTap;
    if (tap != null) {
      tap(product);
    } else {
      onAdd();
    }
  }

  /// What is in the dish, off the catalog — `Product` is the basket's shape
  /// and carries a price and modifiers, not the kitchen's copy.
  String? _ingredients(String lang) {
    final uuid = MenuIdRegistry.instance.productUuidFor(product.id);
    if (uuid == null) return null;
    final text = MenuIdRegistry.instance.dishesById[uuid]?.ingredientsForLang(
      lang,
    );
    return (text == null || text.trim().isEmpty) ? null : text.trim();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final ingredients = metrics.partsMaxLines == 0 ? null : _ingredients(lang);
    final available = product.isAvailable;

    // Низ карточки добавляет, снимок — рассказывает.
    //
    // Нажатие было одно на всю карточку: оно открывало ящик с описанием, а
    // положить блюдо можно было только маленькой кнопкой в углу. Кассир
    // набирает заказ под разговор, и каждое попадание в эту кнопку — отдельное
    // прицеливание; ящик при этом открывался от любого промаха мимо неё.
    // Теперь зона кнопки — весь низ карточки, с названием вместе, а снимок
    // остаётся тем, что открывает описание.
    final addZone = available ? (_needsOptions ? _open : onAdd) : null;

    if (glass) {
      return _GlassDishTile(
        product: product,
        name: product.getNameForLang(lang),
        quantity: quantity,
        available: available,
        isCombo: _isCombo,
        hint: _needsOptions ? l10n.chooseOptions : null,
        comboLabel: l10n.comboLabel,
        stopLabel: l10n.orderGlassStop,
        onOpen: available ? _open : null,
        onAdd: addZone,
      );
    }

    return Opacity(
      opacity: available ? 1 : 0.55,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(metrics.cardRadius),
          // A ring, not a border: a border sits inside the radius and fights
          // the photo's own corners, which reads as a double edge.
          boxShadow: const [
            BoxShadow(
              color: AppColors.borderDefault,
              blurRadius: 0,
              spreadRadius: 1,
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GestureDetector(
              onTap: available ? _open : null,
              child: Stack(
                children: [
                  _Photo(
                    product: product,
                    isCombo: _isCombo,
                    comboLabel: l10n.comboLabel,
                    metrics: metrics,
                  ),
                  // Says why the card is greyed. Without it a cashier reads a
                  // dimmed dish as a broken screen and asks the kitchen.
                  if (!available)
                    Positioned(
                      top: 10,
                      left: 10,
                      child: DsPill(
                        label: l10n.stoplisted,
                        tone: DsTone.error,
                        icon: Icons.block,
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: GestureDetector(
                onTap: addZone,
                // Прозрачная карточка всё равно ловит нажатие: под
                // названием и под составом есть пустое место, и оно тоже
                // низ карточки.
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    metrics.footerSidePadding,
                    metrics.footerTopPadding,
                    metrics.footerSidePadding,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.getNameForLang(lang),
                        style: AppStyle.b1Semibold.copyWith(
                          color: AppColors.textPrimary,
                          fontSize: metrics.nameFontSize,
                          height: metrics.nameLineHeight / metrics.nameFontSize,
                        ),
                        maxLines: metrics.nameMaxLines,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (ingredients != null) ...[
                        const SizedBox(height: 2),
                        // Gives way first: a two-line dish name is rarer than
                        // a long list of what is in it.
                        Flexible(
                          child: Text(
                            ingredients,
                            style: AppStyle.b3Medium.copyWith(
                              color: AppColors.textTertiary,
                              fontSize: metrics.partsFontSize,
                            ),
                            maxLines: metrics.partsMaxLines,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (quantity == 0)
              GestureDetector(
                onTap: addZone,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    metrics.footerSidePadding,
                    0,
                    metrics.footerSidePadding,
                    metrics.footerBottomPadding,
                  ),
                  child: Row(
                    children: [
                      // Expanded, not Flexible: Flexible gives the text its
                      // own width and the button lands beside the label, not
                      // at the edge of the card. Expanded fills the row, so
                      // the button is pushed right and the label still
                      // ellipsises — «Выбрать состав» is wider than a narrow
                      // cell has to spare.
                      Expanded(
                        child: Text(
                          _needsOptions ? l10n.chooseOptions : l10n.addToBasket,
                          style: AppStyle.b3Medium.copyWith(
                            color: AppColors.textFaint,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _AddButton(size: metrics.addButtonSize, onTap: addZone),
                    ],
                  ),
                ),
              )
            else
              // Full-bleed rather than a button inside the padding: the
              // added state has to be legible across a grid of six without
              // drawing a frame around every photo.
              _QuantityStrip(
                quantity: quantity,
                height: metrics.stripHeight,
                onDecrement: onDecrement ?? onRemove,
                onIncrement: onIncrement,
              ),
          ],
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.size, this.onTap});

  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    // Swallows the tap so the card underneath does not also fire.
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        color: AppColors.primary50,
        borderRadius: BorderRadius.circular(AppRadius.r10),
      ),
      child: GlassGlyph.of(
        Icons.add,
        size: size * 0.56,
        color: AppColors.accentBrand,
      ),
    ),
  );
}

/// The dish photo, cropped to fill, carrying the price.
class _Photo extends StatelessWidget {
  const _Photo({
    required this.product,
    required this.isCombo,
    required this.comboLabel,
    required this.metrics,
  });

  final Product product;
  final bool isCombo;
  final String comboLabel;
  final MenuGrid metrics;

  @override
  Widget build(BuildContext context) {
    final url = product.imageUrl;
    // What the cafe actually wrote, not everything flattened to a percent.
    // A dish can carry both: ten percent off, and counting towards a 2 + 1.
    // A box that has not been updated sends a price and a percentage and no
    // kind, and the fallback keeps the badge it has always shown.
    final lang = LanguageProvider.instance.lang;
    final discount =
        product.badge ??
        (product.promoPrice != null && product.promoDiscountPercent != null
            ? PromoBadge(
                kind: PromoKind.percentOff,
                percent: product.promoDiscountPercent,
              )
            : null);
    final badges = [?discount, ?product.offer];

    return AspectRatio(
      // Keeps its share of the card at any column width — 150 of
      // the mock's 268 — rather than staying 150 while the card
      // grows around it.
      aspectRatio: metrics.photoAspectRatio,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (url != null && url.isNotEmpty)
            CachedNetworkImage(
              imageUrl: '${ApiConfig.baseUrl}$url',
              memCacheWidth: photoDecodeWidth(
                context,
                metrics.maxCrossAxisExtent / 2,
              ),
              fit: BoxFit.cover,
              placeholder: (_, _) => const DishPhotoPlaceholder(markSize: 34),
              errorWidget: (_, _, _) =>
                  const DishPhotoPlaceholder(markSize: 34),
            )
          else
            const DishPhotoPlaceholder(markSize: 34),
          if (badges.isNotEmpty)
            Positioned(
              top: 10,
              left: 10,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final badge in badges)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentBrand,
                          borderRadius: BorderRadius.circular(AppRadius.r8),
                        ),
                        child: Text(
                          badge.label(lang),
                          style: AppStyle.b3Semibold.copyWith(
                            color: AppColors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (isCombo)
            Positioned(
              top: 10,
              right: 10,
              child: DsPill(label: comboLabel, tone: DsTone.brand),
            ),
          Positioned(
            bottom: 10,
            right: 10,
            child: _PriceChip(product: product),
          ),
        ],
      ),
    );
  }
}

/// The price, on the photo rather than under it — it belongs to the dish in
/// the picture, and the body below is for words.
class _PriceChip extends StatelessWidget {
  const _PriceChip({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final promo = product.promoPrice;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        // Not solid white: the photo underneath should still read through it.
        color: AppColors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            Money.format(promo ?? product.price),
            style: AppStyle.b2Semibold.copyWith(
              color: promo != null
                  ? AppColors.accentBrand
                  : AppColors.textPrimary,
            ),
          ),
          if (promo != null) ...[
            const SizedBox(width: 6),
            Text(
              Money.amount(product.price),
              style: AppStyle.b4Regular.copyWith(
                color: AppColors.grayscale500,
                decoration: TextDecoration.lineThrough,
                decorationColor: AppColors.grayscale500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The added state: an orange strip across the foot of the card.
class _QuantityStrip extends StatelessWidget {
  const _QuantityStrip({
    required this.quantity,
    required this.height,
    this.onDecrement,
    this.onIncrement,
  });

  final int quantity;
  final double height;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      color: AppColors.accentBrand,
      child: Row(
        children: [
          _StripButton(icon: Icons.remove, height: height, onTap: onDecrement),
          Expanded(
            child: Center(
              child: Text(
                '$quantity',
                style: AppStyle.b2Semibold.copyWith(
                  color: AppColors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          _StripButton(icon: Icons.add, height: height, onTap: onIncrement),
        ],
      ),
    );
  }
}

class _StripButton extends StatelessWidget {
  const _StripButton({required this.icon, required this.height, this.onTap});

  final IconData icon;
  final double height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: SizedBox(
      height: height,
      width: height * 1.18,
      child: GlassGlyph.of(icon, size: height * 0.41, color: AppColors.white),
    ),
  );
}

/// Плитка блюда «Стекла»: снимок 52 px слева вверху, справа от него — то,
/// что о блюде надо знать до нажатия (сколько уже в чеке, «Стоп», акция,
/// комбо), под ними имя в две строки и цена.
class _GlassDishTile extends StatelessWidget {
  const _GlassDishTile({
    required this.product,
    required this.name,
    required this.quantity,
    required this.available,
    required this.isCombo,
    required this.hint,
    required this.comboLabel,
    required this.stopLabel,
    required this.onOpen,
    required this.onAdd,
  });

  final Product product;
  final String name;
  final int quantity;
  final bool available;
  final bool isCombo;

  /// «Выбрать состав» — у блюда с порциями и у комбо; иначе пусто.
  final String? hint;
  final String comboLabel;
  final String stopLabel;

  /// Снимок: открыть описание.
  final VoidCallback? onOpen;

  /// Всё остальное: положить в чек (или открыть выбор, если без него нельзя).
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final lang = LanguageProvider.instance.lang;
    final promo = product.promoPrice;
    final discount =
        product.badge ??
        (promo != null && product.promoDiscountPercent != null
            ? PromoBadge(
                kind: PromoKind.percentOff,
                percent: product.promoDiscountPercent,
              )
            : null);
    final badges = [?discount, ?product.offer];
    final inCheck = quantity > 0;
    final extra = _priceRowBadges(badges, inCheck);
    final ink = available ? AppColors.ink : AppColors.ink3;

    return GlassSurface(
      level: GlassLevel.strong,
      radius: AppRadius.tile,
      blur: false,
      onTap: onAdd,
      child: LayoutBuilder(
        builder: (context, box) => Padding(
          // На низком окне (710 px) плитка ниже макета — поля уже.
          padding: EdgeInsets.symmetric(
            horizontal: 14,
            vertical: box.maxHeight < 146 ? 8 : 12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SizedBox(
                height: AppLayout.dishPhoto,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onOpen,
                      child: Opacity(
                        opacity: available ? 1 : 0.5,
                        child: _GlassPhoto(url: product.imageUrl),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Align(
                        alignment: Alignment.topRight,
                        child: _corner(lang, badges, inCheck),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                name,
                style: AppStyle.body.copyWith(
                  color: ink,
                  fontWeight: FontWeight.w700,
                  height: 19 / 15,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Слева — отметки акций, которым не хватило угла; без них —
                  // прежняя цена у блюда по акции или «Выбрать состав»; у
                  // обычного блюда там пусто (веса в каталоге кассы нет).
                  if (extra.isNotEmpty) ...[
                    Expanded(
                      child: Row(
                        children: [
                          for (final badge in extra)
                            Flexible(
                              child: Padding(
                                padding: const EdgeInsets.only(right: 4),
                                child: GlassChip(
                                  label: badge.label(lang),
                                  kind: GlassChipKind.brand,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ] else if (promo != null || hint != null) ...[
                    Expanded(
                      child: Text(
                        promo != null ? Money.amount(product.price) : hint!,
                        style: AppStyle.caption.copyWith(
                          color: AppColors.ink3,
                          fontWeight: FontWeight.w600,
                          decoration: promo != null
                              ? TextDecoration.lineThrough
                              : null,
                          decorationColor: AppColors.ink3,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        Money.format(promo ?? product.price),
                        style: AppStyle.sum.copyWith(
                          fontSize: 16,
                          height: 20 / 16,
                          fontWeight: FontWeight.w800,
                          color: promo != null ? AppColors.tintInk : ink,
                        ),
                        maxLines: 1,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Правый верхний угол. «Стоп» и число в чеке стоят вместе, друг под
  /// другом: блюдо могли положить до того, как оно кончилось. Акция — в
  /// углу, пока он свободен; иначе она уходит в строку цены.
  Widget _corner(String lang, List<PromoBadge> badges, bool inCheck) {
    if (!available) {
      // Своя плашка, уже общей: рядом со снимком на экране 1024 остаётся
      // около 50 px, и слово должно войти туда целиком.
      final stop = Container(
        height: 24,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.tint,
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
        child: Text(
          stopLabel,
          maxLines: 1,
          style: AppStyle.caption.copyWith(
            color: AppColors.tintInk,
            fontWeight: FontWeight.w800,
            height: 1.1,
          ),
        ),
      );
      // Плашка рисуется в свой размер; ужимается, только если угол ещё
      // уже неё (крупный системный шрифт).
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.topRight,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            stop,
            if (inCheck) ...[
              const SizedBox(height: 4),
              GlassCountBadge(label: '$quantity', size: 24),
            ],
          ],
        ),
      );
    }
    if (inCheck) {
      // Кружок, а не полоса: без этого он растянулся бы на всю ширину.
      return UnconstrainedBox(
        alignment: Alignment.topRight,
        child: GlassCountBadge(label: '$quantity', size: 30),
      );
    }
    if (badges.isNotEmpty) {
      return GlassChip(
        label: badges.first.label(lang),
        kind: GlassChipKind.brand,
      );
    }
    if (isCombo) return GlassChip(label: comboLabel, kind: GlassChipKind.soft);
    return const SizedBox.shrink();
  }

  /// Отметки акций, которым не хватило угла: все — когда угол занят числом
  /// или «Стопом», иначе все, кроме первой.
  List<PromoBadge> _priceRowBadges(List<PromoBadge> badges, bool inCheck) =>
      (!available || inCheck) ? badges : badges.skip(1).toList();
}

class _GlassPhoto extends StatelessWidget {
  const _GlassPhoto({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    const size = AppLayout.dishPhoto;
    const blank = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.photoTop, AppColors.photoBottom],
        ),
      ),
    );
    final link = url;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.inner),
      child: SizedBox(
        width: size,
        height: size,
        child: link != null && link.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: '${ApiConfig.baseUrl}$link',
                memCacheWidth: photoDecodeWidth(context, size),
                fit: BoxFit.cover,
                placeholder: (_, _) => blank,
                errorWidget: (_, _, _) => blank,
              )
            : blank,
      ),
    );
  }
}
