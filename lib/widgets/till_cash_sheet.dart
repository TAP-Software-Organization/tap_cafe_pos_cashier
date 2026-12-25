import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/models.dart';

import '../blocs/blocs.dart';
import '../l10n/app_l10n.dart';
import '../l10n/role_names.dart';
import '../providers/auth_provider.dart';
import '../providers/language_provider.dart';
import '../services/cash_movements_api_service.dart';
import '../utils/api_error_message.dart';
import '../utils/colors.dart';
import '../utils/money.dart';
import '../utils/style.dart';
import '../utils/tokens.dart';
import 'cash_desks_sheet.dart';
import 'ds/ds.dart';
import 'glass_text_field.dart';
import 'pay_glass_kit.dart';

/// «Касса» в шапке: расход из кассы и аванс сотруднику («Бухгалтерия»,
/// фаза 2, Rasul, 8 Dec 2026).
///
/// Видна, только пока смена открыта и у человека есть `accounting.till_cash`
/// — владелец, бухгалтер, администратор, помощник. Кассир её не видит: бокс
/// ответил бы ему 403.
class TillCashButton extends StatelessWidget {
  const TillCashButton({super.key});

  @override
  Widget build(BuildContext context) {
    final may = context.watch<AuthProvider>().user?.canTillCash ?? false;
    if (!may) return const SizedBox.shrink();
    return BlocBuilder<ShiftBloc, ShiftState>(
      buildWhen: (a, b) => a.isOpen != b.isOpen,
      builder: (context, state) {
        if (!state.isOpen) return const SizedBox.shrink();
        final l10n = l10nOf(context);
        final button = Builder(
          // Та же стеклянная таблетка 44 px, что и «Смена» рядом.
          builder: (anchor) => GlassPill(
            label: l10n.tillCashMenu,
            icon: Icons.account_balance_wallet_outlined,
            height: AppLayout.touchMin,
            horizontalPadding: 14,
            onPressed: () => _openMenu(anchor),
          ),
        );
        return Padding(
          padding: const EdgeInsets.only(right: AppSpace.g3),
          child: button,
        );
      },
    );
  }

  /// The two actions, in a menu under the button.
  static Future<void> _openMenu(BuildContext anchor) async {
    final l10n = l10nOfRead(anchor);
    final box = anchor.findRenderObject()! as RenderBox;
    final overlay = Overlay.of(anchor).context.findRenderObject()! as RenderBox;
    final topLeft = box.localToGlobal(
      Offset(0, box.size.height),
      ancestor: overlay,
    );
    final type = await showMenu<String>(
      context: anchor,
      position: RelativeRect.fromRect(
        topLeft & box.size,
        Offset.zero & overlay.size,
      ),
      items: [
        PopupMenuItem(
          value: CashMovementType.expense,
          child: _MenuRow(Icons.receipt_long_outlined, l10n.cashExpense),
        ),
        PopupMenuItem(
          value: CashMovementType.salaryAdvance,
          child: _MenuRow(Icons.payments_outlined, l10n.cashAdvance),
        ),
        PopupMenuItem(
          value: 'DESKS',
          child: _MenuRow(Icons.swap_horiz, l10n.cashDesksMenu),
        ),
      ],
    );
    if (type == null || !anchor.mounted) return;
    if (type == 'DESKS') {
      await showCashDesksSheet(anchor);
      return;
    }
    await showTillCashSheet(anchor, type: type);
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      GlassGlyph.of(icon, size: 20, color: AppColors.ink2),
      const SizedBox(width: AppSpace.g5),
      Flexible(
        child: Text(
          label,
          style: AppStyle.body.copyWith(
            color: AppColors.ink,
            fontWeight: FontWeight.w700,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ],
  );
}

/// The sheet for one movement: an expense (with a category when the cloud's
/// list has reached the box) or an advance (to someone on the staff). The
/// comment is required either way.
class TillCashSheet extends StatefulWidget {
  const TillCashSheet({super.key, required this.type, this.api, this.staffId});

  /// An advance opened from a person's salary row arrives with them chosen.
  final String? staffId;

  /// [CashMovementType.expense] or [CashMovementType.salaryAdvance].
  final String type;
  final CashMovementsApiService? api;

  @override
  State<TillCashSheet> createState() => _TillCashSheetState();
}

class _TillCashSheetState extends State<TillCashSheet> {
  late final CashMovementsApiService _api =
      widget.api ?? CashMovementsApiService();
  final TextEditingController _amount = TextEditingController();
  final TextEditingController _comment = TextEditingController();

  /// One id per sheet: a second press after a timeout is the same movement.
  final String _id = newMovementId();

  List<CashCategory> _categories = const [];
  List<CashStaff> _staff = const [];
  List<CashDesk> _desks = const [];

  /// '' — ящик смены (как всегда); иначе касса, из которой деньги.
  String _deskId = '';
  String? _categoryId;
  late String? _staffId = widget.staffId;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  bool get _isAdvance => widget.type == CashMovementType.salaryAdvance;

  double get _value => double.tryParse(_amount.text.trim()) ?? 0;

  bool get _ready =>
      !_busy &&
      !_loading &&
      _value > 0 &&
      _comment.text.trim().isNotEmpty &&
      (!_isAdvance || _staffId != null);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _amount.dispose();
    _comment.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    // Кассы — если бокс их знает; без них лист такой же, как был.
    _api
        .desks()
        .then((d) {
          if (mounted) setState(() => _desks = d.desks);
        })
        .catchError((_) {});
    try {
      if (_isAdvance) {
        final staff = await _api.staff();
        if (!mounted) return;
        setState(() => _staff = staff);
      } else {
        // No categories is not an error: the comment says it all.
        List<CashCategory> categories = const [];
        try {
          categories = await _api.categories();
        } catch (_) {}
        if (!mounted) return;
        setState(() => _categories = categories);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = apiErrorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final saved = await _api.create(
        id: _id,
        type: widget.type,
        amount: _value,
        comment: _comment.text,
        categoryId: _isAdvance ? null : _categoryId,
        staffId: _isAdvance ? _staffId : null,
        cashDeskId: _deskId.isEmpty ? null : _deskId,
      );
      if (!mounted) return;
      Navigator.of(context).pop(saved);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = apiErrorMessage(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = _categoryLang(context.watch<LanguageProvider>().lang);

    return DsDrawerSheet(
      title: _isAdvance ? l10n.cashAdvance : l10n.cashExpense,
      onClose: () => Navigator.of(context).pop(),
      footer: GlassPrimaryButton(
        label: l10n.cashTakeOut(Money.format(_value)),
        icon: Icons.check,
        busy: _busy,
        onPressed: _ready ? _save : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GlassTextField(
            label: l10n.cashAmount,
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*[.,]?\d{0,2}')),
              TextInputFormatter.withFunction(
                (_, next) =>
                    next.copyWith(text: next.text.replaceAll(',', '.')),
              ),
            ],
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpace.s3),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(AppSpace.s4),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_isAdvance)
            _staff.isEmpty
                ? Text(
                    l10n.cashStaffNone,
                    style: AppStyle.label.copyWith(
                      color: AppColors.ink3,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                : DsPickerField<String>(
                    label: l10n.cashStaff,
                    hint: l10n.cashStaffHint,
                    selected: _staffId,
                    options: [
                      for (final s in _staff)
                        DsPickerOption(
                          value: s.id,
                          label: s.name,
                          // «Официант · +993…»: the role first, muted, under
                          // the name (box 1.1.28; an older box — the phone).
                          caption: _staffCaption(context, s),
                        ),
                    ],
                    onSelected: (id) => setState(() => _staffId = id),
                  )
          else if (_categories.isNotEmpty)
            DsPickerField<String>(
              label: l10n.cashCategory,
              hint: l10n.cashCategoryHint,
              selected: _categoryId,
              options: [
                for (final c in _categories)
                  DsPickerOption(value: c.id, label: c.nameFor(lang)),
              ],
              onSelected: (id) => setState(() => _categoryId = id),
            ),
          if (_desks.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s3),
            DsPickerField<String>(
              label: l10n.cashFromDesk,
              hint: l10n.cashDrawer,
              selected: _deskId,
              options: [
                DsPickerOption(value: '', label: l10n.cashDrawer),
                for (final d in _desks)
                  DsPickerOption(
                    value: d.id,
                    label: d.name,
                    caption: Money.format(d.balance),
                  ),
              ],
              onSelected: (id) => setState(() => _deskId = id),
            ),
          ],
          const SizedBox(height: AppSpace.s3),
          GlassTextField(
            label: l10n.cashComment,
            hintText: l10n.cashCommentHint,
            controller: _comment,
            maxLength: 500,
            minLines: 2,
            maxLines: 4,
            onChanged: (_) => setState(() {}),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpace.g5),
            PayGlassNote(message: _error!),
          ],
        ],
      ),
    );
  }

  /// The language provider says `tm`; the box's category names say `tk`.
  static String _categoryLang(String lang) => lang == 'tm' ? 'tk' : lang;
}

/// Opens the sheet for [type]. Once the box has written the movement, says so
/// and refreshes the shift, whose expected cash has just changed.
Future<CashMovement?> showTillCashSheet(
  BuildContext context, {
  required String type,
  String? staffId,
}) async {
  final saved = await showDsDrawer<CashMovement>(
    context: context,
    builder: (_) => TillCashSheet(type: type, staffId: staffId),
  );
  if (saved == null || !context.mounted) return saved;
  context.read<ShiftBloc>().add(const ShiftFetchCurrent());
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(l10nOfRead(context).cashSaved(Money.format(saved.amount))),
    ),
  );
  return saved;
}

String? _staffCaption(BuildContext context, CashStaff s) {
  final parts = [
    staffRolesLabel(context, s.roles),
    if (s.phone != null && s.phone != s.name) s.phone!,
  ].where((p) => p.isNotEmpty).toList();
  return parts.isEmpty ? null : parts.join(' · ');
}
