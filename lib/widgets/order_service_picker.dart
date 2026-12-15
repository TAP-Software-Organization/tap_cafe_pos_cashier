import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_l10n.dart';
import '../models/app_permissions.dart';
import '../providers/auth_provider.dart';
import '../providers/language_provider.dart';
import '../services/orders_api_service.dart';
import '../services/settings_api_service.dart';
import '../utils/api_error_message.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// Услуги заказа: весь список филиала, с птичками на тех, что стоят.
///
/// Раньше здесь добавляли по одной, а снимали крестиком на карточке — две
/// разные двери к одному и тому же. Теперь одна: кассир видит, что на
/// заказе, и переставляет птички. Обслуживание, встающее само, тоже тут —
/// с птичкой, и снять её можно, если позволено.
///
/// Панель, а не выпадающий список: услуг может быть десяток, у каждой своя
/// цена и знак, и выбирать из них надо глядя на цены, а не на одни названия.
///
/// Список тянется с коробки при открытии, а не держится в состоянии экрана:
/// услугу могли завести минуту назад в соседней вкладке настроек.
class OrderServicePicker extends StatefulWidget {
  const OrderServicePicker({
    super.key,
    required this.orderId,
    required this.applied,
    this.note,
    this.tableId,
  });

  final String orderId;

  /// Стол заказа: из копий одной общей услуги (строка на каждый стол)
  /// показывается та, что про этот стол.
  final String? tableId;

  /// Какие услуги уже стоят на заказе — по id из справочника.
  final Set<String> applied;

  /// Чем кассир объяснил снятое в прошлый раз.
  final String? note;

  @override
  State<OrderServicePicker> createState() => _OrderServicePickerState();
}

class _OrderServicePickerState extends State<OrderServicePicker> {
  final SettingsApiService _settings = SettingsApiService();
  final OrdersApiService _orders = OrdersApiService();

  List<ServiceChargeRow> _rows = const [];
  late final Set<String> _ticked = {...widget.applied};
  late final TextEditingController _note = TextEditingController(
    text: widget.note ?? '',
  );
  bool _loading = true;
  bool _saving = false;
  String? _error;

  /// Что-то переставили — иначе кнопка сохранения не нужна.
  bool get _changed =>
      !_setEquals(_ticked, widget.applied) ||
      _note.text.trim() != (widget.note ?? '').trim();

  static bool _setEquals(Set<String> a, Set<String> b) =>
      a.length == b.length && a.every(b.contains);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final rows = await _settings.fetchServiceCharges();
      if (!mounted) return;
      // «По закупочной» — только тому, у кого orders.cost_price: коробка
      // остальным ответит 403, и показывать им птичку незачем. Уже стоящую
      // показываем всем — иначе сохранение тихо сняло бы её (и тоже 403).
      bool mayCost;
      try {
        mayCost = context.read<AuthProvider>().user?.canCostPrice ?? false;
      } on ProviderNotFoundException {
        mayCost = false;
      }
      setState(() {
        // Выключенная услуга не предлагается — выключили, значит не продаём,
        // — но если она уже стоит на этом заказе, её надо показать: иначе
        // сохранение тихо сняло бы то, чего кассир не видел.
        _rows = rows
            .where((r) => r.isActive || widget.applied.contains(r.id))
            .where(
              (r) => !r.atCost || mayCost || widget.applied.contains(r.id),
            )
            .toList();
        _rows = serviceRowsForOrder(_rows, widget.tableId, widget.applied);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = apiErrorMessage(error);
        _loading = false;
      });
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _orders.setServiceCharges(
        orderId: widget.orderId,
        serviceChargeIds: _ticked.toList(),
        note: _note.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        // Слова коробки, а не «Exception: …»: кассир читает отказ, а не
        // имя класса.
        _error = apiErrorMessage(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return DsDrawerSheet(
      title: l10n.orderServices,
      subtitle: l10n.orderServicesHint,
      onClose: () => Navigator.of(context).pop(),
      child: _loading
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_rows.isEmpty)
                  Text(
                    l10n.noServiceCharges,
                    style: AppStyle.b2Regular.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                for (final row in _rows) _row(row),
                const SizedBox(height: AppSpace.s4),
                // Заметка внизу, под птичками: её пишут после того, как сняли,
                // а не до.
                Text(
                  l10n.orderServiceWaiveNote,
                  style: AppStyle.b3Medium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpace.s2),
                TextField(
                  controller: _note,
                  maxLength: 400,
                  maxLines: 2,
                  minLines: 2,
                  textInputAction: TextInputAction.done,
                  style: AppStyle.b2Regular,
                  decoration: InputDecoration(
                    hintText: l10n.orderServiceWaiveNoteHint,
                    counterText: '',
                    filled: true,
                    fillColor: AppColors.backgroundSecondary,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.r12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                if (_error != null) ...[
                  const SizedBox(height: AppSpace.s3),
                  Text(
                    _error!,
                    style: AppStyle.b2Regular.copyWith(
                      color: AppColors.textError,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpace.s4),
                DsButton.primary(
                  label: l10n.save,
                  expand: true,
                  busy: _saving,
                  onPressed: _changed ? _save : null,
                ),
              ],
            ),
    );
  }

  Widget _row(ServiceChargeRow row) {
    final sign = row.isDiscount ? '−' : '';
    final price = row.atCost
        ? l10nOf(context).costPriceLabel
        : row.isPercent
        ? '$sign${_formatAmount(row.amount)} %'
        : '$sign${Money.format(row.amount)}';
    final ticked = _ticked.contains(row.id);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s2),
      child: InkWell(
        onTap: _saving
            ? null
            : () => setState(() {
                if (ticked) {
                  _ticked.remove(row.id);
                } else {
                  _ticked.add(row.id);
                }
              }),
        borderRadius: BorderRadius.circular(AppRadius.r12),
        child: Container(
          padding: const EdgeInsets.all(AppSpace.s4),
          decoration: BoxDecoration(
            color: AppColors.backgroundSecondary,
            borderRadius: BorderRadius.circular(AppRadius.r12),
            border: Border.all(
              color: ticked ? AppColors.borderBrand : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              // Птичка, а не переключатель: это выбор из списка, а не
              // настройка.
              Icon(
                ticked ? Icons.check_box : Icons.check_box_outline_blank,
                size: 22,
                color: ticked ? AppColors.textBrand : AppColors.textTertiary,
              ),
              const SizedBox(width: AppSpace.s3),
              Expanded(
                // На языке кассы, как и строка услуги на карточке заказа:
                // «Обслуживание», а не «Service».
                child: Text(
                  row.nameForLang(LanguageProvider.instance.lang),
                  style: AppStyle.b1Medium,
                ),
              ),
              const SizedBox(width: AppSpace.s3),
              Text(
                price,
                style: AppStyle.b1Semibold.copyWith(
                  color: row.isDiscount
                      ? AppColors.textSuccess
                      : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _formatAmount(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toString();
}

/// Услуги, которые имеет смысл предложить этому заказу (13 Dec 2026, Расул:
/// «дохуя дублированных услуг»).
///
/// Пробить можно любую услугу. Но одна общая услуга, привязанная к нескольким
/// столам, хранится строкой на каждый стол — и показывалась столько раз,
/// сколько столов. Одинаковые на вид (название, знак, тип, сумма) теперь
/// показываются одной строкой: той, что уже стоит на заказе, иначе той, что
/// про стол этого заказа, иначе первой.
List<ServiceChargeRow> serviceRowsForOrder(
  List<ServiceChargeRow> rows,
  String? tableId,
  Set<String> applied,
) {
  int rank(ServiceChargeRow r) => applied.contains(r.id)
      ? 0
      : (tableId != null && r.tableId == tableId)
          ? 1
          : 2;
  String look(ServiceChargeRow r) => [
        r.name.trim().toLowerCase(),
        r.direction,
        r.chargeType,
        r.amount.toStringAsFixed(2),
      ].join('|');

  final mine = rows;
  final best = <String, ServiceChargeRow>{};
  for (final r in mine) {
    if (applied.contains(r.id)) continue;
    final key = look(r);
    final held = best[key];
    if (held == null || rank(r) < rank(held)) best[key] = r;
  }
  final appliedLooks = {
    for (final r in mine)
      if (applied.contains(r.id)) look(r),
  };
  // Порядок справочника сохраняется.
  return [
    for (final r in mine)
      if (applied.contains(r.id) ||
          (!appliedLooks.contains(look(r)) && identical(best[look(r)], r)))
        r,
  ];
}

/// Открыть услуги заказа. Возвращает true, если набор изменили.
Future<bool> showOrderServicePicker(
  BuildContext context, {
  required String orderId,
  Set<String> applied = const {},
  String? note,
  String? tableId,
}) async {
  final changed = await showDsDrawer<bool>(
    context: context,
    builder: (_) => OrderServicePicker(
      orderId: orderId,
      applied: applied,
      note: note,
      tableId: tableId,
    ),
  );
  return changed ?? false;
}
