import 'package:baytown_admin/l10n/app_l10n.dart';
import 'package:baytown_admin/utils/colors.dart';
import 'package:baytown_admin/utils/style.dart';
import 'package:baytown_admin/widgets/buttons.dart';
import 'package:baytown_admin/widgets/placeholder_image.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/providers.dart';
import '../services/services.dart';

class OrderCard extends StatelessWidget {
  final Order order;
  final VoidCallback? onEditPressed;

  const OrderCard({super.key, required this.order, this.onEditPressed});

  Color _getStatusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return Colors.yellow.shade700;
      case OrderStatus.accepted:
        return Colors.green;
      case OrderStatus.cancelled:
        return Colors.red;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        children: [
          _buildHeader(context),
          Container(
            width: double.infinity,
            height: 1,
            color: AppColors.backgroundDefault,
          ),

          _buildContent(context),
        ],
      ),
    );
  }

  String _orderTypeDisplay(BuildContext context, OrderType type) {
    final l = l10nOf(context);
    switch (type) {
      case OrderType.dineIn:
        return l.orderTypeDineIn;
      case OrderType.takeaway:
        return l.orderTypeTakeaway;
      case OrderType.delivery:
        return l.orderTypeDelivery;
    }
  }

  String _orderStatusDisplay(BuildContext context, OrderStatus status) {
    final l = l10nOf(context);
    switch (status) {
      case OrderStatus.pending:
        return l.pending;
      case OrderStatus.accepted:
        return l.accepted;
      case OrderStatus.cancelled:
        return l.cancelled;
    }
  }

  /// Format as "16:56  27 / 12 / 2026"
  String _formatOrderDateTime(DateTime? dateTime) {
    if (dateTime == null) return '';
    final time = DateFormat('HH:mm').format(dateTime);
    final date = DateFormat('dd / MM / yyyy').format(dateTime);
    return '$time  $date';
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: Row(
        children: [
          // Order ID
          Text(
            order.id?.toString() ?? '',
            style: AppStyle.b1Medium.copyWith(color: AppColors.textTertiary),
          ),
          SizedBox(width: 20),
          Container(height: 24, width: 1, color: AppColors.backgroundDefault),
          SizedBox(width: 20),
          Text('#${order.orderNumber?.toString()}', style: AppStyle.b1Semibold),
          SizedBox(width: 20),
          Container(height: 24, width: 1, color: AppColors.backgroundDefault),
          SizedBox(width: 20),
          Text(
            order.type == OrderType.delivery &&
                    order.deliveryPrice != null &&
                    order.deliveryPrice! > 0
                ? '${_orderTypeDisplay(context, order.type)} - ${order.deliveryPrice!.toStringAsFixed(0)} ${l10nOf(context).man}'
                : _orderTypeDisplay(context, order.type),
            style: AppStyle.b1Medium.copyWith(color: AppColors.textTertiary),
          ),
          SizedBox(width: 20),
          Container(height: 24, width: 1, color: AppColors.backgroundDefault),
          SizedBox(width: 20),
          Text(
            order.device ?? '',
            style: AppStyle.b1Medium.copyWith(color: AppColors.textTertiary),
          ),
          SizedBox(width: 20),
          Container(height: 24, width: 1, color: AppColors.backgroundDefault),
          SizedBox(width: 20),
          Text(
            '${order.calculateTotal().toStringAsFixed(2)} man',
            style: AppStyle.b1Semibold.copyWith(color: AppColors.textBrand),
          ),
          Spacer(),
          Text(
            _formatOrderDateTime(order.updatedAt?.add(Duration(hours: 5))),
            style: AppStyle.b1Medium.copyWith(color: AppColors.textTertiary),
          ),
          SizedBox(width: 32),
          Container(
            padding: EdgeInsets.symmetric(vertical: 9, horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(40),
              color: order.status == OrderStatus.accepted
                  ? AppColors.backgroundSuccessSoft
                  : order.status == OrderStatus.pending
                  ? AppColors.backgroundWarningSoft
                  : AppColors.backgroundErrorSoft,
            ),
            child: Row(
              children: [
                SvgPicture.asset(
                  height: 20,
                  width: 20,
                  'assets/icons/${order.status == OrderStatus.accepted
                      ? 'CheckCircle'
                      : order.status == OrderStatus.pending
                      ? 'Timer'
                      : 'Prohibit'}.svg',
                ),
                SizedBox(width: 6),
                Text(
                  _orderStatusDisplay(context, order.status),
                  style: AppStyle.b2Semibold.copyWith(
                    color: order.status == OrderStatus.accepted
                        ? AppColors.textSuccess
                        : order.status == OrderStatus.pending
                        ? AppColors.textWarning
                        : AppColors.textError,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(20),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 10,
              child: Wrap(
                spacing: 12,
                runSpacing: 20,
                children: ([
                  ...order.items.where((i) => i.modificators.isEmpty),
                  ...order.items.where((i) => i.modificators.isNotEmpty),
                ]).map((item) => itemCard(context, item)).toList(),
              ),
            ),
            Container(
              width: 1,
              margin: EdgeInsets.only(right: 20),
              color: AppColors.backgroundDefault,
            ),
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10nOf(context).comment,
                    style: AppStyle.b2Medium.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                  Text(
                    order.notes ?? l10nOf(context).nothingInComments,
                    style: AppStyle.b1Medium,
                  ),
                  Spacer(),
                  _buildActionButtons(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget itemCard(BuildContext context, OrderItem item) {
    return Padding(
      padding: const EdgeInsets.only(right: 30),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 80,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  height: 80,
                  width: 80,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadiusGeometry.circular(16),
                    color: AppColors.backgroundDefault,
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: Center(
                          child: CachedNetworkImage(
                            imageUrl:
                                '${ApiService.baseUrl}${item.product?.imageUrl}',
                            height: 58,
                            width: 58,
                            errorWidget: (_, _, _) => PlaceholderImage(),
                          ),
                        ),
                      ),
                      Positioned(
                        top: -10,
                        left: -12,
                        child: Container(
                          height: 32,
                          width: 32,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Center(
                            child: Text(
                              item.quantity.toString() + 'x',
                              style: AppStyle.b2Semibold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  item.product?.getNameForLang(
                        LanguageProvider.instance.lang,
                      ) ??
                      '',
                  textAlign: TextAlign.center,
                  style: AppStyle.b3Semibold,
                ),
                SizedBox(height: 2),
                Text(
                  '${(item.totalPrice ?? item.product!.price).toStringAsFixed(2)} TMT',
                  style: AppStyle.b3Semibold.copyWith(
                    color: AppColors.textBrand,
                  ),
                ),
              ],
            ),
          ),
          if (item.modificators.isNotEmpty) ...[
            Container(
              margin: EdgeInsets.only(top: 16),
              width: 12,
              height: 8,
              color: AppColors.backgroundDefault,
            ),
            Container(
              decoration: BoxDecoration(
                color: AppColors.backgroundDefault,
                borderRadius: BorderRadius.circular(16),
              ),
              padding: EdgeInsets.all(6),
              child: IntrinsicWidth(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: List.generate(
                    item.modificators.length,
                    (index) => Container(
                      margin: EdgeInsets.only(top: index == 0 ? 0 : 7),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(40),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Text(
                                item.modificators[index].getNameForLang(
                                  LanguageProvider.instance.lang,
                                ),
                                style: AppStyle.b3Semibold,
                              ),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 12,
                            color: AppColors.backgroundDefault,
                          ),
                          SizedBox(width: 6),
                          Text(
                            '${item.modificators[index].price.toStringAsFixed(2)}m',
                            style: AppStyle.b3Medium.copyWith(
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Row(
      children: [
        if (order.status == OrderStatus.accepted)
          Expanded(
            child: BistroButton(
              onPressed: () => _showReprintDialog(context),
              text: l10nOf(context).reprint,
              color: AppColors.backgroundDefault,
              style: AppStyle.b2Semibold,
              padding: EdgeInsets.symmetric(vertical: 8),
            ),
          )
        else if (order.status == OrderStatus.pending) ...[
          Expanded(
            child: BistroButton(
              onPressed: () => _acceptOrder(context),
              text: l10nOf(context).accept,
              color: AppColors.foregroundSuccess,
              style: AppStyle.b2Semibold.copyWith(color: AppColors.white),
              padding: EdgeInsets.symmetric(vertical: 8),
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: BistroButton(
              onPressed: onEditPressed ?? () {},
              text: l10nOf(context).edit,
              color: AppColors.backgroundDefault,
              style: AppStyle.b2Semibold,
              padding: EdgeInsets.symmetric(vertical: 8),
            ),
          ),
        ],

        // ] else if (order.status == OrderStatus.cancelled) ...[
        //   Expanded(
        //     child: BistroButton(
        //       onPressed: () {},
        //       text: l10nOf(context).addToBasket,
        //       color: AppColors.backgroundDefault,
        //       style: AppStyle.b2Semibold,
        //       padding: EdgeInsets.symmetric(vertical: 8),
        //     ),
        //   ),
        // ],
        if (order.status == OrderStatus.pending) ...[
          SizedBox(width: 12),
          Expanded(
            child: BistroButton(
              onPressed: () => _cancelOrder(context),
              text: l10nOf(context).cancelOrder,
              color: AppColors.backgroundErrorSoft,
              style: AppStyle.b2Semibold.copyWith(color: AppColors.textError),
              padding: EdgeInsets.symmetric(vertical: 8),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _acceptOrder(BuildContext context) async {
    try {
      await context.read<OrderProvider>().acceptOrder(order.id!);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10nOf(context).orderAccepted('${order.orderNumber ?? order.id}'),
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10nOf(context).errorAcceptingOrder(e.toString())),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _rejectOrder(BuildContext context) async {
    try {
      await context.read<OrderProvider>().cancelOrder(order.id!);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10nOf(context).orderRejected('${order.orderNumber ?? order.id}'),
            ),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10nOf(context).errorRejectingOrder(e.toString())),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _cancelOrder(BuildContext context) async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        contentPadding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        backgroundColor: AppColors.backgroundTertiary,

        content: SizedBox(
          width: 240,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                height: 72,
                width: 72,
                margin: EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.backgroundErrorSoft,
                  borderRadius: BorderRadius.circular(100),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.close_rounded,
                  size: 48,
                  color: AppColors.textError,
                ),
              ),

              Text(
                l10nOf(context).cancelOrderTitle,
                style: AppStyle.h4Semibold,
              ),
              SizedBox(height: 2),
              Text(
                l10nOf(
                  context,
                ).cancelOrderConfirm('${order.orderNumber ?? order.id}'),
              ),
              SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: BistroButton.secondary(
                      width: 100,
                      padding: EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 8,
                      ),
                      onPressed: () => Navigator.of(context).pop(false),
                      color: AppColors.backgroundSecondary,
                      boxShadow: [
                        BoxShadow(
                          offset: Offset(0, 3),
                          color: AppColors.backgroundDefault,
                        ),
                      ],
                      child: Text(
                        l10nOf(context).no,
                        style: AppStyle.b2Semibold,
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: BistroButton.primary(
                      padding: EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 8,
                      ),
                      onPressed: () => Navigator.of(context).pop(true),
                      child: Text(l10nOf(context).yes, style: AppStyle.b2Semibold),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        await context.read<OrderProvider>().cancelOrder(order.id!);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                l10nOf(
                  context,
                ).orderCancelled('${order.orderNumber ?? order.id}'),
              ),
              backgroundColor: Colors.orange,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10nOf(context).errorCancellingOrder(e.toString())),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  void _showReprintDialog(BuildContext context) {
    showDialog<List<Printer>>(
      context: context,
      builder: (ctx) => _ReprintDialog(order: order),
    ).then((selected) async {
      if (selected == null || selected.isEmpty || !context.mounted) return;
      final orderId = order.id;
      if (orderId == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10nOf(context).errorLabel('Order has no id')),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }
      final printerIds = selected.map((p) => p.id).whereType<int>().toList();
      if (printerIds.isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                l10nOf(context).errorLabel('Selected printers have no id'),
              ),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }
      try {
        await ApiService().reprintOrder(orderId, printerIds);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                l10nOf(
                  context,
                ).orderPrintedSuccess('${order.orderNumber ?? order.id}'),
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10nOf(context).errorLabel(e.toString())),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    });
  }

  Future<void> _printOrder(BuildContext context) async {
    try {
      // Show loading indicator
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              const SizedBox(width: 16),
              Text(
                l10nOf(
                  context,
                ).printingOrder('${order.orderNumber ?? order.id}'),
              ),
            ],
          ),
          backgroundColor: Colors.blue,
          duration: const Duration(seconds: 3),
        ),
      );

      // Create printer service
      final printerService = PrinterService();

      // Scan for printers if none selected
      if (!printerService.hasPrinter) {
        await printerService.scanForPrinters();
      }

      if (!printerService.hasPrinter) {
        throw PrinterException(
          l10nOf(context).noPrinterFound,
        );
      }

      // Print kitchen ticket
      await printerService.printOrder(order, isKitchen: true);

      if (context.mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10nOf(
                context,
              ).orderPrintedSuccess('${order.orderNumber ?? order.id}'),
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } on PrinterException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10nOf(context).printerError(e.message)),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: l10nOf(context).details,
              textColor: Colors.white,
              onPressed: () {
                _showPrinterErrorDialog(context, e.message);
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10nOf(context).errorPrinting(e.toString())),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  void _showPrinterErrorDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.print_disabled, color: Colors.orange),
            const SizedBox(width: 12),
            Text(l10nOf(context).printerErrorTitle),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message),
            const SizedBox(height: 16),
            Text(
              l10nOf(context).troubleshooting,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(l10nOf(context).checkPrinterConnected),
            Text(l10nOf(context).verifyPrinterOn),
            Text(l10nOf(context).checkCable),
            Text(l10nOf(context).scanAgain),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10nOf(context).close),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              _scanAndRetryPrint(context);
            },
            icon: const Icon(Icons.search),
            label: Text(l10nOf(context).scanAndRetry),
          ),
        ],
      ),
    );
  }

  Future<void> _scanAndRetryPrint(BuildContext context) async {
    try {
      final printerService = PrinterService();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10nOf(context).scanningForPrinters),
          duration: const Duration(seconds: 2),
        ),
      );

      final printers = await printerService.scanForPrinters();

      if (printers.isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10nOf(context).noPrintersFound),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10nOf(context).foundPrintersRetry(printers.length)),
            backgroundColor: Colors.green,
          ),
        );

        await _printOrder(context);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10nOf(context).scanFailed(e.toString())),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

class _ReprintDialog extends StatefulWidget {
  final Order order;

  const _ReprintDialog({required this.order});

  @override
  State<_ReprintDialog> createState() => _ReprintDialogState();
}

class _ReprintDialogState extends State<_ReprintDialog> {
  List<Printer> _printers = [];
  final Set<String> _selectedNames = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPrinters();
  }

  Future<void> _loadPrinters() async {
    try {
      final list = await ApiService().getPrinters();
      if (mounted) {
        setState(() {
          _printers = list;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  List<Printer> get _selectedPrinters =>
      _printers.where((p) => _selectedNames.contains(p.name)).toList();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      contentPadding: EdgeInsets.zero,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 320,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.borderDefault),
              ),
            ),
            child: Text(l10nOf(context).choosePrinter, style: AppStyle.h5Semibold),
          ),
          SizedBox(
            width: 320,
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                    child: Text(
                      l10nOf(context).errorLabel(_error!),
                      style: AppStyle.b2Medium.copyWith(
                        color: AppColors.textError,
                      ),
                    ),
                  )
                : _printers.isEmpty
                ? Center(
                    child: Text(
                      l10nOf(context).noPrintersFound,
                      style: AppStyle.b2Medium,
                    ),
                  )
                : Column(
                    children: List.generate(_printers.length, (index) {
                      final p = _printers[index];
                      final isSelected = _selectedNames.contains(p.name);
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            if (isSelected) {
                              _selectedNames.remove(p.name);
                            } else {
                              _selectedNames.add(p.name);
                            }
                          });
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            vertical: 14,
                            horizontal: 20,
                          ),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: AppColors.borderDefault,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Text(p.name, style: AppStyle.b2Medium),
                              Spacer(),
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.textSuccess
                                      : AppColors.white,
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.textSuccess
                                        : AppColors.borderDefault,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.check,
                                  color: AppColors.white,
                                  size: 16,
                                ),
                              ),
                              // CheckboxListTile(
                              //   value: isSelected,
                              //   onChanged: (v) {
                              //     setState(() {
                              //       if (v == true) {
                              //         _selectedNames.add(p.name);
                              //       } else {
                              //         _selectedNames.remove(p.name);
                              //       }
                              //     });
                              //   },
                              //   title: Text(p.name, style: AppStyle.b2Medium),
                              //   subtitle: p.ip.isNotEmpty
                              //       ? Text(
                              //           p.ip,
                              //           style: AppStyle.b3Medium.copyWith(
                              //             color: AppColors.textTertiary,
                              //           ),
                              //         )
                              //       : null,
                              // ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: BistroButton.primary(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              onPressed: _selectedNames.isEmpty
                  ? () {}
                  : () => Navigator.of(context).pop(_selectedPrinters),
              boxShadow: [],
              child: Text(l10nOf(context).reprint, style: AppStyle.b1Semibold),
            ),
          ),
        ],
      ),
    );
  }
}
