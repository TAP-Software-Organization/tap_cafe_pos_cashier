import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import '../services/review_api_service.dart';
import '../utils/api_error_message.dart';
import '../utils/cancel_reasons.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import '../widgets/ds/ds.dart';

/// «На проверке»: скидки, отмены после кухни, отменённые заказы, списания,
/// снятые услуги, закрытые без денег, возвраты (8 дек 2026).
///
/// Касса никого не ждёт: всё это уже сделано, админ смотрит после и ставит
/// «Проверено» или «Вопрос» с заметкой. Отметка пишется на боксе один раз и
/// уезжает в кабинет; там та же очередь.
class ReviewTabScreen extends StatefulWidget {
  const ReviewTabScreen({super.key, this.api, this.now});

  final ReviewApiService? api;

  /// Для тестов: «сейчас», от которого считаются «сегодня» и «7 дней».
  final DateTime Function()? now;

  @override
  State<ReviewTabScreen> createState() => _ReviewTabScreenState();
}

class _ReviewTabScreenState extends State<ReviewTabScreen> {
  late final ReviewApiService _api = widget.api ?? ReviewApiService();

  String _filter = 'open';
  int _days = 7;
  ReviewPage? _page;
  bool _loading = true;
  bool _boxTooOld = false;
  String? _error;
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  DateTime get _from {
    final now = (widget.now ?? DateTime.now)();
    final today = DateTime(now.year, now.month, now.day);
    return today.subtract(Duration(days: _days - 1));
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await _api.list(filter: _filter, from: _from);
      if (!mounted) return;
      setState(() {
        _page = page;
        _loading = false;
        _boxTooOld = false;
      });
    } on BoxTooOld {
      if (!mounted) return;
      setState(() {
        _boxTooOld = true;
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

  Future<void> _mark(ReviewItem item, String status) async {
    String? note;
    if (status == 'QUESTION') {
      note = await _askNote();
      if (note == null) return;
    }
    setState(() => _busy.add(item.key));
    try {
      await _api.mark(item, status: status, note: note);
      if (!mounted) return;
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(apiErrorMessage(error))));
    } finally {
      if (mounted) setState(() => _busy.remove(item.key));
    }
  }

  Future<String?> _askNote() =>
      showDialog<String>(context: context, builder: (_) => const _NoteDialog());

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final page = _page;
    return Padding(
      padding: const EdgeInsets.all(AppSpace.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpace.s3,
            runSpacing: AppSpace.s3,
            children: [
              DsSegment<String>(
                items: [
                  DsSegmentItem(value: 'open', label: l10n.rvOpen),
                  DsSegmentItem(value: 'question', label: l10n.rvQuestions),
                  DsSegmentItem(value: 'checked', label: l10n.rvCheckedList),
                  DsSegmentItem(value: 'all', label: l10n.rvAll),
                ],
                value: _filter,
                onChanged: (v) {
                  setState(() => _filter = v);
                  _load();
                },
              ),
              DsSegment<int>(
                items: [
                  DsSegmentItem(value: 1, label: l10n.rvToday),
                  DsSegmentItem(value: 7, label: l10n.rvWeek),
                  DsSegmentItem(value: 30, label: l10n.rvMonth),
                ],
                value: _days,
                onChanged: (v) {
                  setState(() => _days = v);
                  _load();
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s4),
          if (page != null && !_boxTooOld)
            Text(
              l10n.rvSummary(page.open, page.total),
              style: AppStyle.b1Semibold,
            ),
          if (_error != null)
            Text(
              _error!,
              style: AppStyle.b2Regular.copyWith(color: AppColors.textError),
            ),
          const SizedBox(height: AppSpace.s3),
          Expanded(child: _body(l10n)),
        ],
      ),
    );
  }

  Widget _body(AppLocalizations l10n) {
    if (_loading && _page == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_boxTooOld) {
      return Center(
        child: Text(
          l10n.rvBoxTooOld,
          style: AppStyle.b1Medium,
          textAlign: TextAlign.center,
        ),
      );
    }
    final items = _page?.items ?? const <ReviewItem>[];
    if (items.isEmpty) {
      return Center(
        child: Text(
          _filter == 'open' ? l10n.rvEmptyOpen : l10n.rvEmpty,
          style: AppStyle.b2Regular.copyWith(color: AppColors.textTertiary),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpace.s2),
        itemBuilder: (_, i) => _ReviewRow(
          item: items[i],
          busy: _busy.contains(items[i].key),
          onChecked: () => _mark(items[i], 'CHECKED'),
          onQuestion: () => _mark(items[i], 'QUESTION'),
        ),
      ),
    );
  }
}

/// Вид пункта словами. Незнакомый вид (бокс новее) — как есть.
String reviewKindLabel(AppLocalizations l10n, String kind) {
  switch (kind) {
    case 'DISCOUNT':
      return l10n.rvKindDiscount;
    case 'LINE_CANCEL':
      return l10n.rvKindLineCancel;
    case 'ORDER_CANCEL':
      return l10n.rvKindOrderCancel;
    case 'WRITE_OFF':
      return l10n.rvKindWriteOff;
    case 'SERVICE_WAIVED':
      return l10n.rvKindServiceWaived;
    case 'UNPAID_CLOSE':
      return l10n.rvKindUnpaidClose;
    case 'REFUND':
      return l10n.rvKindRefund;
    case 'PAYMENT_VOID':
      return l10n.rvKindPaymentVoid;
    default:
      return kind;
  }
}

/// Что было — одной строкой: блюдо или услуга, кому в долг, причина, заметка.
String reviewDetails(AppLocalizations l10n, ReviewItem item) {
  final e = item.extra;
  final parts = <String>[
    if (e['name'] is String) e['name'] as String,
    if (item.kind == 'UNPAID_CLOSE')
      e['onTab'] == true
          ? [l10n.rvOnTab, if (e['debtor'] is String) e['debtor']].join(': ')
          : l10n.rvNoPayment,
    if (item.kind == 'WRITE_OFF' && e['unpaid'] == true) l10n.rvNothingPaid,
    if (item.kind == 'LINE_CANCEL' && e['chargeGuest'] == true)
      l10n.rvGuestPays,
    if (e['removed'] is List)
      (e['removed'] as List)
          .whereType<Map>()
          .map((r) => '${r['name'] ?? ''}')
          .join(', '),
    if (item.reason != null && item.reason!.isNotEmpty)
      item.kind == 'LINE_CANCEL'
          ? cancelReasonLabel(l10n, item.reason)
          : item.reason!,
    if (item.note != null && item.note!.isNotEmpty) item.note!,
  ];
  return parts.where((p) => p.isNotEmpty).join(' · ');
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.item,
    required this.busy,
    required this.onChecked,
    required this.onQuestion,
  });

  final ReviewItem item;
  final bool busy;
  final VoidCallback onChecked;
  final VoidCallback onQuestion;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final when = item.at == null
        ? ''
        : DateFormat('dd.MM HH:mm').format(item.at!);
    final details = reviewDetails(l10n, item);
    final mark = item.review;
    return Container(
      key: ValueKey('review-${item.key}'),
      padding: const EdgeInsets.all(AppSpace.s4),
      decoration: BoxDecoration(
        color: AppColors.backgroundSecondary,
        borderRadius: BorderRadius.circular(AppRadius.r12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  [
                    reviewKindLabel(l10n, item.kind),
                    if (item.number != null) '#${item.number}',
                  ].join(' · '),
                  style: AppStyle.b1Medium,
                ),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(details, style: AppStyle.b2Regular),
                ],
                const SizedBox(height: 2),
                Text(
                  [
                    item.who ?? l10n.rvUnknown,
                    when,
                  ].where((s) => s.isNotEmpty).join(' · '),
                  style: AppStyle.paraXs.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
                if (mark != null) ...[
                  const SizedBox(height: AppSpace.s2),
                  DsPill(
                    label: [
                      mark.isQuestion
                          ? l10n.rvQuestionBy(mark.by ?? '')
                          : l10n.rvCheckedBy(mark.by ?? ''),
                      if (mark.note != null && mark.note!.isNotEmpty)
                        mark.note!,
                    ].join(' — '),
                    tone: mark.isQuestion ? DsTone.warning : DsTone.success,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpace.s3),
          Text(Money.format(item.amount), style: AppStyle.b1Semibold),
          const SizedBox(width: AppSpace.s3),
          DsButton(
            key: ValueKey('review-check-${item.key}'),
            label: l10n.rvMarkChecked,
            size: DsButtonSize.sm,
            icon: Icons.check,
            busy: busy,
            onPressed: busy || mark?.status == 'CHECKED' ? null : onChecked,
          ),
          const SizedBox(width: AppSpace.s2),
          DsButton(
            key: ValueKey('review-ask-${item.key}'),
            label: l10n.rvMarkQuestion,
            size: DsButtonSize.sm,
            icon: Icons.help_outline,
            onPressed: busy ? null : onQuestion,
          ),
        ],
      ),
    );
  }
}

/// Asks for the question's note. Owns its controller, so it is disposed only
/// after the dialog has left the screen.
class _NoteDialog extends StatefulWidget {
  const _NoteDialog();

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    return AlertDialog(
      title: Text(l10n.rvQuestionTitle),
      content: TextField(
        key: const ValueKey('review-note'),
        controller: _controller,
        autofocus: true,
        maxLength: 400,
        decoration: InputDecoration(hintText: l10n.rvNoteHint),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: Text(l10n.rvSave),
        ),
      ],
    );
  }
}
