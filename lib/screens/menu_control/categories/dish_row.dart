import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';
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
import '../../../widgets/buttons.dart';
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

  const DishRow({
    super.key,
    this.product,
    required this.categoryId,
    required this.index,
  });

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

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border(
          top: BorderSide(color: AppColors.borderDefault, width: 1),
        ),
      ),
      child: Row(
        children: [
          if (canManageMenu)
            index >= 0
                ? ReorderableDragStartListener(
                    index: index,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      child: Icon(
                        Icons.drag_handle,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  )
                : Container(
                    padding: const EdgeInsets.all(8),
                    child: Icon(
                      Icons.drag_handle,
                      color: AppColors.textTertiary.withValues(alpha: 0.3),
                    ),
                  )
          else
            const SizedBox(width: 8),
          const SizedBox(width: 8),
          // Снимок заполняет плитку, а не лежит в ней квадратиком.
          //
          // Внутри была ещё рамка в шесть точек, а снимок вписывался целиком:
          // широкая фотография превращалась в полоску посреди пустого
          // квадрата, и список блюд читался как список пустых плиток. Гость
          // видит тот же снимок обрезанным по карточке — здесь он такой же.
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 48,
              height: 48,
              color: AppColors.backgroundDefault,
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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        product?.getNameForLang(lang) ?? '',
                        style: AppStyle.b1Semibold,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      height: 16,
                      width: 1,
                      color: AppColors.borderDefault,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${product?.price.toStringAsFixed(2) ?? ''} ${Money.currency}',
                      style: AppStyle.b1Semibold,
                    ),
                  ],
                ),
                if (showCost) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${l10nOf(context).foodCost} '
                    '${cost.percent!.toStringAsFixed(1)}%'
                    '${cost.cost == null ? '' : ' · ${cost.cost!.toStringAsFixed(2)} ${Money.currency}'}',
                    style: AppStyle.b3Medium.copyWith(
                      // Дороже обычного — тем же порогом, что в кабинете и в
                      // таблице «Склад → Фудкост»: одно блюдо не может быть
                      // дорогим на одной странице и нормальным на другой.
                      color: cost.isHot
                          ? AppColors.textWarning
                          : AppColors.textTertiary,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    // A dish nobody has described yet. It sells and deducts
                    // nothing, so the shelf drifts from the day it appeared
                    // — and a cafe only finds that out at a stocktake
                    // unless the list says so where the dish is.
                    if (product?.hasTechCard == false)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.backgroundErrorSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          l10nOf(context).dishNoTechCard,
                          style: AppStyle.b3Semibold.copyWith(
                            color: AppColors.textError,
                          ),
                        ),
                      ),
                    // Тип обязателен: getNameForLang — extension-метод, а на
                    // dynamic расширения не ищутся, и строка падала на первом
                    // же блюде с добавкой.
                    for (final Modificator extra
                        in product?.modificators ?? const <Modificator>[])
                      Container(
                        padding: const EdgeInsets.fromLTRB(8, 4, 6, 4),
                        decoration: BoxDecoration(
                          color: AppColors.backgroundDefault,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              extra.getNameForLang(lang),
                              style: AppStyle.b3Semibold,
                            ),
                            const SizedBox(width: 6),
                            Container(
                              width: 1,
                              height: 12,
                              color: AppColors.borderStrong,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${extra.price.toStringAsFixed(2)}m',
                              style: AppStyle.b3Medium.copyWith(
                                color: AppColors.textTertiary,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Row(
            children: [
              if (canManageMenu) ...[
                AppButton.secondary(
                  onPressed: () => openDishEditor(
                    context,
                    product: product,
                    categoryId: categoryId,
                  ),
                  text: l10nOf(context).edit,
                  style: AppStyle.b3Semibold,
                  color: AppColors.backgroundDefault,
                  boxShadow: const [],
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 7,
                  ),
                ),
                const SizedBox(width: 8),
                AppButton(
                  onPressed: () => _handleDelete(context),
                  text: l10nOf(context).delete,
                  style: AppStyle.b3Semibold.copyWith(
                    color: AppColors.textError,
                  ),
                  color: AppColors.backgroundErrorSoft,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              if (canSetActive)
                DsSwitch(
                  value: product?.isAvailable ?? true,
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
          ),
        ],
      ),
    );
  }

  /// Nothing has been uploaded yet, and tapping the slot opens the picker —
  /// so the slot asks for a photo rather than standing in for one.
  Widget _imagePlaceholder() => Center(
    child: SvgPicture.asset(
      'assets/icons/CameraPlus.svg',
      height: 32,
      width: 32,
    ),
  );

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
