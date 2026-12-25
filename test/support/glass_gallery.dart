import 'package:flutter/material.dart';
import 'package:tap_console/utils/colors.dart';
import 'package:tap_console/utils/glass_layout.dart';
import 'package:tap_console/utils/style.dart';
import 'package:tap_console/widgets/ds/ds.dart';

/// Все компоненты «Стекла» на одном экране — как раздел кассы: полоса
/// сверху, вкладки, карточки, справа колонка действий.
///
/// Один и тот же экран рисуют тест (`glass_kit_test.dart`: помещается ли на
/// 1366×768 и 1024×768) и снимок (`test/preview/glass_foundation_…`:
/// посмотреть глазами и сравнить с макетом).
class GlassGallery extends StatefulWidget {
  const GlassGallery({super.key});

  @override
  State<GlassGallery> createState() => _GlassGalleryState();
}

class _GlassGalleryState extends State<GlassGallery> {
  String _hall = 'main';
  int _segment = 0;
  bool _switch = true;
  final _amount = TextEditingController(text: '900');

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Widget _caption(String text) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 6, top: 2),
    child: Text(
      text,
      style: AppStyle.caption.copyWith(
        color: AppColors.ink3,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GlassTopBar(
                  title: 'Стол 7',
                  subtitle: 'Основной зал · Мерген · 4 гостя · 1 ч 12 мин',
                  backLabel: 'Столы',
                  onBack: () {},
                  actions: [
                    GlassPill(
                      label: 'Гость: Аман',
                      icon: Icons.person_outline,
                      height: 44,
                      horizontalPadding: 14,
                      onPressed: () {},
                    ),
                    const GlassStatusDot(
                      label: 'На связи',
                      color: AppColors.ok,
                    ),
                    GlassClock(now: () => DateTime(2026, 12, 25, 19, 54)),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: GlassTabs<String>(
                        height: 56,
                        value: _hall,
                        onChanged: (v) => setState(() => _hall = v),
                        tabs: const [
                          GlassTab(
                            value: 'all',
                            label: 'Все залы',
                            count: '14 / 48',
                          ),
                          GlassTab(
                            value: 'main',
                            label: 'Основной',
                            count: '9 / 20',
                          ),
                          GlassTab(
                            value: 'terrace',
                            label: 'Терраса',
                            count: '2 / 8',
                          ),
                          GlassTab(value: 'vip', label: 'VIP', alert: '2'),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    GlassIconButton(
                      icon: Icons.search,
                      tooltip: 'Найти стол по номеру',
                      size: 56,
                      onPressed: () {},
                    ),
                    const SizedBox(width: 6),
                    GlassIconButton(
                      icon: Icons.check,
                      tooltip: 'Только занятые',
                      size: 56,
                      selected: true,
                      onPressed: () {},
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _controls()),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: GlassLayout.of(context).narrow ? 264 : 300,
                        child: _pay(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: SizedBox(
              width: GlassLayout.of(context).actionTileWideWidth,
              child: GlassActionColumn(
                bottom: GlassActionTile.wide(
                  label: 'К заказам',
                  icon: Icons.arrow_back,
                  onPressed: () {},
                ),
                children: [
                  GlassActionTile.wide(
                    label: 'Зал',
                    icon: Icons.grid_view_outlined,
                    count: '14 / 48',
                    tone: GlassTileTone.selected,
                    onPressed: () {},
                  ),
                  GlassActionTile.wide(
                    label: 'Доставка',
                    icon: Icons.local_shipping_outlined,
                    alert: '2',
                    onPressed: () {},
                  ),
                  GlassActionTile.wide(
                    label: 'С собой',
                    icon: Icons.shopping_bag_outlined,
                    count: '2',
                    onPressed: () {},
                  ),
                  GlassActionTile.wide(
                    label: 'Новый заказ',
                    icon: Icons.add,
                    tone: GlassTileTone.primary,
                    onPressed: () {},
                  ),
                  GlassActionTile.wide(
                    label: 'Отменить',
                    icon: Icons.close,
                    tone: GlassTileTone.danger,
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _controls() {
    return GlassCard(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _caption('Кнопки: главная, подсказка шага, стеклянная, опасная'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                GlassPrimaryButton.compact(
                  label: 'Открыть и принять',
                  onPressed: () {},
                ),
                GlassPill(
                  label: 'Назначить курьера',
                  tone: GlassPillTone.selected,
                  onPressed: () {},
                ),
                GlassPill(
                  label: 'Оплатить',
                  icon: Icons.credit_card,
                  onPressed: () {},
                ),
                GlassPill(
                  label: 'Отказать',
                  tone: GlassPillTone.danger,
                  onPressed: () {},
                ),
                GlassPill(
                  label: 'Новый гость',
                  icon: Icons.add,
                  tone: GlassPillTone.strong,
                  height: 44,
                  onPressed: () {},
                ),
                GlassIconButton(
                  icon: Icons.chevron_left,
                  tooltip: 'Назад',
                  onPressed: () {},
                ),
                GlassIconButton(
                  icon: Icons.chevron_right,
                  tooltip: 'Вперёд',
                  badge: '3',
                  onPressed: () {},
                ),
              ],
            ),
            const SizedBox(height: 12),
            _caption('Чипы состояния'),
            const Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                GlassChip(label: '2 новых', kind: GlassChipKind.brand),
                GlassChip(label: 'Готовится · 12 мин', kind: GlassChipKind.ok),
                GlassChip(label: 'Игра 0:37', kind: GlassChipKind.time),
                GlassChip(label: 'Бронь 20:00', kind: GlassChipKind.book),
                GlassChip(label: 'Просит счёт', kind: GlassChipKind.wait),
                GlassChip(label: 'Стоп', kind: GlassChipKind.tint),
                GlassChip(label: 'Подано', kind: GlassChipKind.soft),
              ],
            ),
            const SizedBox(height: 12),
            _caption('Строки гостя'),
            GlassInfoRow(
              icon: Icons.phone_outlined,
              title: '+993 65 12-34-56',
              subtitle: 'Aýgül Annaýewa · 14 визитов',
              onTap: () {},
            ),
            const SizedBox(height: 6),
            GlassInfoRow(
              icon: Icons.place_outlined,
              title: 'ул. Гёроглы, 12, кв. 40',
              subtitle: 'Район «Берзенги» · доставка 23,00',
              onTap: () {},
            ),
            const SizedBox(height: 6),
            const GlassInfoRow(
              icon: Icons.two_wheeler_outlined,
              title: 'Курьер не назначен',
              trailing: GlassChip(label: 'Ждёт', kind: GlassChipKind.wait),
            ),
            const SizedBox(height: 12),
            _caption('Прежний набор Ds*, перекрашенный'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                DsButton.primary(label: 'Сохранить', onPressed: () {}),
                DsButton(label: 'Печать', icon: Icons.print, onPressed: () {}),
                DsButton(
                  label: 'Удалить',
                  variant: DsButtonVariant.danger,
                  onPressed: () {},
                ),
                DsButton(
                  label: 'Тихая',
                  variant: DsButtonVariant.neutral,
                  size: DsButtonSize.sm,
                  onPressed: () {},
                ),
                const DsButton(label: 'Выключена'),
                DsSegment<int>(
                  value: _segment,
                  onChanged: (v) => setState(() => _segment = v),
                  items: const [
                    DsSegmentItem(value: 0, label: 'Сегодня'),
                    DsSegmentItem(value: 1, label: 'Неделя', badge: 7),
                    DsSegmentItem(value: 2, label: 'Месяц'),
                  ],
                ),
                DsSwitch(
                  value: _switch,
                  onChanged: (v) => setState(() => _switch = v),
                ),
                const DsBadge(
                  label: 'Смена открыта',
                  tone: DsTone.success,
                  showDot: true,
                ),
                const DsBadge(label: 'Долг', tone: DsTone.error),
                const DsPill(label: 'x2', tone: DsTone.warning),
                DsTagChip(label: 'Острое', selected: true, onTap: () {}),
                DsTagChip(label: 'Без лука', onTap: () {}),
                // В ряду, как над сеткой меню: сама по себе вкладка
                // занимает всю ширину, что ей дают.
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DsChoiceChip(
                      label: 'Шашлыки',
                      selected: true,
                      count: 12,
                      onTap: () {},
                    ),
                    const SizedBox(width: 6),
                    DsChoiceChip(label: 'Супы', selected: false, onTap: () {}),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _pay() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassCard(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'К оплате',
                style: AppStyle.body.copyWith(color: AppColors.ink2),
              ),
              Text(
                '845,50',
                style: AppStyle.amount.copyWith(color: AppColors.ink),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            clipBehavior: Clip.none,
            child: GlassNumpad(controller: _amount, keyHeight: 76),
          ),
        ),
        const SizedBox(height: 10),
        GlassPrimaryButton(
          label: 'Принять',
          sub: '900,00',
          icon: Icons.check,
          onPressed: () {},
        ),
      ],
    );
  }
}

/// Экран с клавиатурой, как `GlassKbSearch.png`: сверху то, что ищут,
/// снизу клавиатура во всю ширину.
class GlassKeyboardGallery extends StatefulWidget {
  const GlassKeyboardGallery({
    super.key,
    this.layout = GlassKeyboardLayout.ru,
    this.text = 'шаш',
    this.label = 'Найти блюдо',
    this.capitalizeFirst = false,
  });

  final GlassKeyboardLayout layout;
  final String text;
  final String label;
  final bool capitalizeFirst;

  @override
  State<GlassKeyboardGallery> createState() => _GlassKeyboardGalleryState();
}

class _GlassKeyboardGalleryState extends State<GlassKeyboardGallery> {
  late final _controller = TextEditingController(text: widget.text);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GlassTopBar(
            title: 'Стол 7',
            subtitle: 'Поиск блюда',
            backLabel: 'К заказу',
            onBack: () {},
            actions: [
              const GlassStatusDot(label: 'На связи', color: AppColors.ok),
              GlassClock(now: () => DateTime(2026, 12, 25, 19, 54)),
            ],
          ),
          const Spacer(),
          GlassKeyboard(
            controller: _controller,
            label: widget.label,
            initialLayout: widget.layout,
            capitalizeFirst: widget.capitalizeFirst,
            labels: const GlassKeyboardLabels(done: 'Готово', space: 'Пробел'),
            onDone: () {},
            onHide: () {},
          ),
        ],
      ),
    );
  }
}
