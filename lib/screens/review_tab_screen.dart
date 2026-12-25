import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/app_l10n.dart';
import '../l10n/app_localizations.dart';
import '../services/review_api_service.dart';
import '../utils/api_error_message.dart';
import '../utils/cancel_reasons.dart';
import '../utils/colors.dart';
import '../utils/glass_layout.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import '../widgets/ds/ds.dart';
import '../widgets/glass_text_field.dart';
import '../widgets/pay_glass_kit.dart';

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
    final g = GlassLayout.of(context);
    final pad = g.screenPad;
    final hasSummary = page != null && !_boxTooOld;
    // На узком экране счётчику в верхнем ряду места нет — он в карточке.
    final summaryOnTop = hasSummary && !g.narrow;
    return Padding(
      padding: EdgeInsets.fromLTRB(pad, 0, pad, pad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Сверху, как на макете: что показывать, за какой срок, а справа —
          // сколько ждёт проверки.
          Row(
            children: [
              Flexible(
                flex: 5,
                child: GlassTabs<String>(
                  tabs: [
                    GlassTab(value: 'open', label: l10n.rvOpen),
                    GlassTab(value: 'question', label: l10n.rvQuestions),
                    GlassTab(value: 'checked', label: l10n.rvCheckedList),
                    GlassTab(value: 'all', label: l10n.rvAll),
                  ],
                  value: _filter,
                  moreLabel: l10n.glassMore,
                  onChanged: (v) {
                    setState(() => _filter = v);
                    _load();
                  },
                ),
              ),
              SizedBox(width: pad),
              Flexible(
                flex: 4,
                child: GlassTabs<int>(
                  tabs: [
                    GlassTab(value: 1, label: l10n.rvToday),
                    GlassTab(value: 7, label: l10n.rvWeek),
                    GlassTab(value: 30, label: l10n.rvMonth),
                  ],
                  value: _days,
                  moreLabel: l10n.glassMore,
                  onChanged: (v) {
                    setState(() => _days = v);
                    _load();
                  },
                ),
              ),
              if (summaryOnTop) ...[
                SizedBox(width: pad),
                Expanded(
                  flex: 3,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Text(
                      l10n.rvSummary(page.open, page.total),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: AppStyle.label.copyWith(
                        color: AppColors.ink2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          SizedBox(height: pad),
          Expanded(
            child: GlassCard(
              padding: const EdgeInsets.all(AppSpace.g6),
              clip: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (hasSummary && !summaryOnTop)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
                      child: Text(
                        l10n.rvSummary(page.open, page.total),
                        style: AppStyle.label.copyWith(
                          color: AppColors.ink2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.g3),
                      child: PayGlassNote(message: _error!),
                    ),
                  Expanded(child: _body(l10n)),
                ],
              ),
            ),
          ),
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
          style: AppStyle.body.copyWith(
            color: AppColors.ink,
            fontWeight: FontWeight.w700,
          ),
          textAlign: TextAlign.center,
        ),
      );
    }
    final items = _page?.items ?? const <ReviewItem>[];
    if (items.isEmpty) {
      return Center(
        child: Text(
          _filter == 'open' ? l10n.rvEmptyOpen : l10n.rvEmpty,
          style: AppStyle.body.copyWith(color: AppColors.ink3),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: EdgeInsets.zero,
        itemCount: items.length,
        separatorBuilder: (_, _) => const GlassHair(),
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
    final checked = mark?.status == 'CHECKED';
    return Padding(
      key: ValueKey('review-${item.key}'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Row(
        children: [
          // Что случилось и кто это сделал.
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  [
                    reviewKindLabel(l10n, item.kind),
                    if (item.number != null) '#${item.number}',
                  ].join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.body.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    item.who ?? l10n.rvUnknown,
                    when,
                  ].where((s) => s.isNotEmpty).join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyle.caption.copyWith(color: AppColors.ink3),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.g5),
          // Подробности и отметка проверяющего.
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (details.isNotEmpty)
                  Text(
                    details,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.label.copyWith(
                      color: AppColors.ink2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                if (mark != null) ...[
                  const SizedBox(height: AppSpace.g2),
                  _MarkChip(
                    label: [
                      mark.isQuestion
                          ? l10n.rvQuestionBy(mark.by ?? '')
                          : l10n.rvCheckedBy(mark.by ?? ''),
                      if (mark.note != null && mark.note!.isNotEmpty)
                        mark.note!,
                    ].join(' — '),
                    question: mark.isQuestion,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpace.g5),
          Text(
            Money.format(item.amount),
            maxLines: 1,
            style: AppStyle.sum.copyWith(color: AppColors.ink),
          ),
          const SizedBox(width: AppSpace.g5),
          // «Проверено» — чёрная, пока пункт ждёт проверки; уже проверенный
          // второй раз не отмечают.
          // Пока бокс отвечает — крутилка на месте подписи.
          PayGlassBusy(
            busy: busy,
            dark: !checked,
            child: GlassPill(
              key: ValueKey('review-check-${item.key}'),
              label: l10n.rvMarkChecked,
              icon: Icons.check,
              tone: checked ? GlassPillTone.strong : GlassPillTone.selected,
              blur: false,
              onPressed: busy || checked ? null : onChecked,
            ),
          ),
          const SizedBox(width: AppSpace.g3),
          GlassPill(
            key: ValueKey('review-ask-${item.key}'),
            label: l10n.rvMarkQuestion,
            icon: Icons.chat_bubble_outline,
            tone: GlassPillTone.strong,
            blur: false,
            onPressed: busy ? null : onQuestion,
          ),
        ],
      ),
    );
  }
}

/// Отметка проверяющего: вопрос — на жёлтом, «проверено» — на зелёном.
class _MarkChip extends StatelessWidget {
  const _MarkChip({required this.label, required this.question});

  final String label;
  final bool question;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: question ? AppColors.waitSoft : AppColors.okSoft,
      borderRadius: BorderRadius.circular(AppRadius.chip),
    ),
    child: Text(
      label,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: AppStyle.caption.copyWith(
        color: question ? AppColors.waitInk : AppColors.ok,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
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
    // Заметку набирают своей клавиатурой; диалог поднимается над ней, как
    // поднимался над системной.
    return GlassKeyboardAvoider(
      child: AlertDialog(
        title: Text(l10n.rvQuestionTitle),
        content: SizedBox(
          width: 420,
          child: GlassTextField(
            key: const ValueKey('review-note'),
            controller: _controller,
            autofocus: true,
            maxLength: 400,
            hintText: l10n.rvNoteHint,
            keyboardLabel: l10n.rvQuestionTitle,
          ),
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
      ),
    );
  }
}
