import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../utils/tokens.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

import '../../../blocs/blocs.dart';
import '../../../config/api_config.dart';
import '../../../l10n/app_l10n.dart';
import '../../../models/models.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/language_provider.dart';
import '../../../utils/colors.dart';
import '../../../utils/menu_id_registry.dart';
import '../../../utils/money.dart';
import '../../../utils/style.dart';
import '../../../widgets/confirm_dialog.dart';
import '../../../widgets/dish_photo_placeholder.dart';
import '../../../widgets/ds/ds.dart';
import '../dish_edit_screen.dart';
import '../../../utils/photo_decode.dart';

/// One dish in a category: what it is called, what it costs, what comes with
/// it, and the three things that can be done to it from the list.
///
/// Editing is not one of them in place any more — it opens
/// [DishEditScreen]. The fields used to unfold inside this row, which put a
/// form the height of the screen where a line of a list had been.
class DishRow extends StatelessWidget {
  final Product? product;
  final int categoryId;
  final int index;

  /// Режим «Порядок»: у строки появляется ручка, за которую её тянут.
  /// В обычном виде ручки нет — так на макете `GlassMenu`.
  final bool reorderMode;

  const DishRow({
    super.key,
    this.product,
    required this.categoryId,
    required this.index,
    this.reorderMode = false,
    this.count,
    this.categoryLabel,
    this.onMove,
    this.busy = false,
  });

  /// Перестановка стрелкой: с какого места на какое. Категория шлёт событие
  /// сама и держит строки выключенными, пока перестановка не отразилась в
  /// состоянии. Null — строка шлёт событие напрямую.
  final void Function(int from, int to)? onMove;

  /// Предыдущая перестановка ещё не отразилась: стрелки и ручка выключены.
  final bool busy;

  /// Название категории — у строки в результатах поиска, где блюда разных
  /// категорий стоят одним списком.
  final String? categoryLabel;

  /// Сколько блюд в категории — последней строке некуда вниз. Null — стрелок
  /// нет, только ручка.
  final int? count;

  @override
  Widget build(BuildContext context) {
    final canManageMenu =
        context.watch<AuthProvider>().user?.canManageMenu ?? false;
    final canSetActive =
        context.watch<AuthProvider>().user?.canSetActive ?? false;
    final lang = LanguageProvider.instance.lang;
    // Фудкост рядом с блюдом (Расул, 17 дек 2026): сколько порция съедает от
    // своей цены. Цифру считает бокс и видит только тот, кому открыт склад —
    // без прав карта пуста, и строка молчит.
    final uuid = product == null
        ? null
        : MenuIdRegistry.instance.productUuidFor(product!.id);
    final cost = uuid == null
        ? null
        : context.select<MenuControlBloc, DishFoodCost?>(
            (bloc) => bloc.state.foodCosts[uuid],
          );
    final showCost = cost != null && cost.percent != null;

    final available = product?.isAvailable ?? true;
    // Подпись читаем здесь: список «⋯» строится уже после сборки строки.
    final deleteLabel = l10nOf(context).delete;
    final extras = product?.modificators ?? const <Modificator>[];
    // Вторая строка, серым: фудкост, а если его нет — что у блюда нет
    // техкарты; следом — добавки, которые идут с блюдом.
    //
    // A dish nobody has described yet sells and deducts nothing, so the
    // shelf drifts from the day it appeared — the list says so where the
    // dish is.
    final String? costLine = showCost
        ? '${l10nOf(context).foodCost} '
              '${cost.percent!.toStringAsFixed(1)}%'
              '${cost.cost == null ? '' : ' · ${Money.format(cost.cost!)}'}'
        : null;
    final noTechCard = product?.hasTechCard == false;

    // Строка макета GlassMenu: фото, название и серая вторая строка, цена,
    // выключатель «в продаже», таблетка «Изменить». Удаление — под «⋯».
    return Container(
      constraints: const BoxConstraints(minHeight: 66),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.hair, width: 1)),
      ),
      child: Row(
        children: [
          if (canManageMenu && reorderMode && index >= 0 && count != null) ...[
            // Стрелки рядом с ручкой: на сенсорной кассе они надёжнее
            // перетаскивания. Событие то же, что шлёт перетаскивание.
            for (final up in const [true, false])
              Tooltip(
                message: up
                    ? l10nOf(context).secGlassMoveUp
                    : l10nOf(context).secGlassMoveDown,
                child: InkResponse(
                  key: ValueKey('dish_${up ? 'up' : 'down'}_${product?.id}'),
                  radius: 24,
                  onTap: busy || (up ? index == 0 : index == count! - 1)
                      ? null
                      : () {
                          final to = up ? index - 1 : index + 1;
                          if (onMove != null) return onMove!(index, to);
                          context.read<MenuControlBloc>().add(
                            MenuControlReorderProducts(
                              categoryId: categoryId,
                              oldIndex: index,
                              newIndex: to,
                            ),
                          );
                        },
                  child: SizedBox(
                    width: 30,
                    height: AppLayout.touchMin,
                    child: Center(
                      child: GlassGlyph(
                        up ? GlassIcons.up : GlassIcons.down,
                        size: 20,
                        color: busy || (up ? index == 0 : index == count! - 1)
                            ? AppColors.hair
                            : AppColors.ink2,
                      ),
                    ),
                  ),
                ),
              ),
          ],
          if (canManageMenu && reorderMode) ...[
            index >= 0
                ? ReorderableDragStartListener(
                    index: index,
                    enabled: !busy,
                    child: const SizedBox(
                      width: AppLayout.touchMin,
                      height: AppLayout.touchMin,
                      child: Center(
                        child: GlassGlyph(
                          // Ручка порядка: у макета своего значка «тянуть» нет.
                          GlassIcons.swap,
                          size: 20,
                          color: AppColors.ink3,
                        ),
                      ),
                    ),
                  )
                : const SizedBox(width: AppLayout.touchMin),
          ],
          // Снимок заполняет плитку, а не лежит в ней квадратиком: гость
          // видит тот же снимок обрезанным по карточке — здесь он такой же.
          // В режиме «Порядок» снимка нет: его место занимают стрелки и
          // ручка, а порядок читают по названиям.
          if (!(canManageMenu && reorderMode)) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.chip),
              child: Container(
                width: 48,
                height: 48,
                // Пустая плитка фото — как на макете: серый градиент без значка.
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.photoTop, AppColors.photoBottom],
                  ),
                ),
                child: product?.imageUrl != null
                    ? CachedNetworkImage(
                        imageUrl: '${ApiConfig.baseUrl}${product!.imageUrl!}',
                        memCacheWidth: photoDecodeWidth(context, 48),
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => _photoMissing(),
                        errorWidget: (_, __, ___) => _photoMissing(),
                      )
                    : _imagePlaceholder(),
              ),
            ),
            const SizedBox(width: 12),
          ] else
            const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  product?.getNameForLang(lang) ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.body.copyWith(
                    fontWeight: FontWeight.w700,
                    color: available ? AppColors.ink : AppColors.ink2,
                  ),
                ),
                if (categoryLabel != null)
                  Text(
                    categoryLabel!,
                    key: ValueKey('dish_category_${product?.id}'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink2,
                    ),
                  ),
                if (costLine != null)
                  Text(
                    costLine,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      // Дороже обычного — тем же порогом, что в кабинете и в
                      // таблице «Склад → Фудкост».
                      color: cost!.isHot ? AppColors.waitInk : AppColors.ink2,
                    ),
                  ),
                if (noTechCard)
                  Text(
                    l10nOf(context).dishNoTechCard,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: costLine == null ? AppColors.ink2 : AppColors.ink3,
                    ),
                  ),
                // Что идёт с блюдом: добавки, одной серой строкой.
                //
                // Тип обязателен: getNameForLang — extension-метод, а на
                // dynamic расширения не ищутся.
                if (extras.isNotEmpty)
                  Text(
                    [
                      for (final Modificator extra in extras)
                        '${extra.getNameForLang(lang)} '
                            '${Money.format(extra.price)}',
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.caption.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink3,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            product == null ? '' : Money.format(product!.price),
            maxLines: 1,
            softWrap: false,
            style: AppStyle.sum.copyWith(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: available ? AppColors.ink : AppColors.ink2,
            ),
          ),
          if (canSetActive) ...[
            const SizedBox(width: 14),
            DsSwitch(
              value: available,
              onChanged: product == null
                  ? null
                  : (value) {
                      context.read<MenuControlBloc>().add(
                        MenuControlToggleAvailability(
                          productId: product!.id,
                          isAvailable: value,
                        ),
                      );
                    },
            ),
          ],
          // В режиме «Порядок» строку только двигают: «Изменить» и «⋯»
          // уступают место стрелкам и ручке — иначе на 1024 строке тесно.
          if (canManageMenu && !reorderMode) ...[
            const SizedBox(width: 12),
            GlassPill(
              label: l10nOf(context).edit,
              icon: Icons.edit_outlined,
              tone: GlassPillTone.strong,
              height: AppLayout.touchMin,
              horizontalPadding: AppSpace.g6,
              blur: false,
              onPressed: () => openDishEditor(
                context,
                product: product,
                categoryId: categoryId,
              ),
            ),
            const SizedBox(width: 6),
            // Удаление на макете в строке не стоит — оно под «⋯», с тем же
            // подтверждением.
            PopupMenuButton<int>(
              tooltip: l10nOf(context).delete,
              icon: const GlassGlyph(GlassIcons.more, size: 20),
              onSelected: (_) => _handleDelete(context),
              itemBuilder: (_) => [
                PopupMenuItem<int>(
                  value: 0,
                  height: AppLayout.control,
                  child: Text(
                    deleteLabel,
                    style: AppStyle.body.copyWith(
                      color: AppColors.tintInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// Фото не загружено: пустая плитка, как на макете.
  Widget _imagePlaceholder() => const SizedBox.shrink();

  /// A photo this dish does have, which has not arrived. A camera here would
  /// say there is none and invite a second upload over the first.
  Widget _photoMissing() => const Center(child: ZakazetMark());

  void _handleDelete(BuildContext context) {
    if (product == null) return;

    showConfirmDialog(
      context: context,
      title: l10nOfRead(context).deleteProduct,
      message: l10nOfRead(context).deleteProductConfirm(
        product!.getNameForLang(LanguageProvider.instance.lang),
      ),
      cancelLabel: l10nOfRead(context).cancel,
      confirmLabel: l10nOfRead(context).delete,
      confirmIsDestructive: true,
      onConfirm: () {
        context.read<MenuControlBloc>().add(
          MenuControlDeleteProduct(product!.id),
        );
      },
    );
  }
}
