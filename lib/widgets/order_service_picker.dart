import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
import '../services/orders_api_service.dart';
import '../services/settings_api_service.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'ds/ds.dart';

/// Выбор услуги филиала, которую ставят на заказ.
///
/// Панель, а не выпадающий список: услуг может быть десяток, у каждой своя
/// цена и знак, и выбирать из них надо глядя на цены, а не на одни названия.
///
/// Список тянется с коробки при открытии, а не держится в состоянии экрана:
/// услугу могли завести минуту назад в соседней вкладке настроек.
class OrderServicePicker extends StatefulWidget {
  const OrderServicePicker({super.key, required this.orderId});

  final String orderId;

  @override
  State<OrderServicePicker> createState() => _OrderServicePickerState();
}

class _OrderServicePickerState extends State<OrderServicePicker> {
  final SettingsApiService _settings = SettingsApiService();
  final OrdersApiService _orders = OrdersApiService();

  List<ServiceChargeRow> _rows = const [];
  bool _loading = true;
  String? _busyId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await _settings.fetchServiceCharges();
      if (!mounted) return;
      setState(() {
        // Выключенные не предлагаются: выключили — значит не продаём.
        _rows = rows.where((r) => r.isActive).toList();
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = '$error';
        _loading = false;
      });
    }
  }

  Future<void> _apply(ServiceChargeRow row) async {
    setState(() {
      _busyId = row.id;
      _error = null;
    });
    try {
      await _orders.addServiceCharge(
        orderId: widget.orderId,
        serviceChargeId: row.id,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busyId = null;
        _error = '$error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);

    return DsDrawerSheet(
      title: l10n.addOrderService,
      subtitle: l10n.addOrderServiceHint,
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
                for (final row in _rows) _row(context, row),
                if (_error != null) ...[
                  const SizedBox(height: AppSpace.s3),
                  Text(
                    _error!,
                    style: AppStyle.b2Regular.copyWith(
                      color: AppColors.textError,
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _row(BuildContext context, ServiceChargeRow row) {
    final sign = row.isDiscount ? '−' : '';
    final price = row.isPercent
        ? '$sign${_formatAmount(row.amount)} %'
        : '$sign${Money.format(row.amount)}';
    final busy = _busyId == row.id;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s2),
      child: InkWell(
        onTap: _busyId == null ? () => _apply(row) : null,
        borderRadius: BorderRadius.circular(AppRadius.r12),
        child: Container(
          padding: const EdgeInsets.all(AppSpace.s4),
          decoration: BoxDecoration(
            color: AppColors.backgroundSecondary,
            borderRadius: BorderRadius.circular(AppRadius.r12),
          ),
          child: Row(
            children: [
              Expanded(
                // Название как его завели: форма в настройках собирает одно,
                // а не по одному на язык.
                child: Text(row.name, style: AppStyle.b1Medium),
              ),
              const SizedBox(width: AppSpace.s3),
              if (busy)
                const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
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

/// Открыть выбор услуги. Возвращает true, если услугу поставили.
Future<bool> showOrderServicePicker(
  BuildContext context, {
  required String orderId,
}) async {
  final applied = await showDsDrawer<bool>(
    context: context,
    builder: (_) => OrderServicePicker(orderId: orderId),
  );
  return applied ?? false;
}
