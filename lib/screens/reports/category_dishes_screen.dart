import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_l10n.dart';
import '../../models/report_json.dart';
import '../../printing/paper.dart';
import '../../printing/paper_preview.dart';
import '../../printing/report_paper.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/setup_provider.dart';
import '../../utils/colors.dart';
import '../../utils/glass_layout.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';
import 'report_kit.dart';

/// The dishes of one category, reached by the arrow beside it in «По
/// категориям».
///
/// The rows are the ones already on the dishes report — the screen narrows
/// what it was given rather than asking the box again, so it opens at once
/// and always agrees with the report behind it.
class CategoryDishesScreen extends StatelessWidget {
  const CategoryDishesScreen({
    super.key,
    required this.category,
    required this.folder,
    required this.items,
    required this.periodLabel,
  });

  /// The category's name, as the manager sees it in their language.
  final String category;

  /// The folder it sits in, when it sits in one — shown over the title, so a
  /// «Десерты» of one folder is not mistaken for another's.
  final String? folder;

  final List<ReportJson> items;

  /// The window the figures are for, spelled as on the report.
  final String periodLabel;

  @override
  Widget build(BuildContext context) {
    // Экран открывается поверх вкладки целиком, как и раньше; облик — тот
    // же, что у отчётов: сияние, стекло, действия правой колонкой.
    return GlassBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: _Body(
            category: category,
            folder: folder,
            items: items,
            periodLabel: periodLabel,
          ),
        ),
      ),
    );
  }
}

class _Body extends StatefulWidget {
  const _Body({
    required this.category,
    required this.folder,
    required this.items,
    required this.periodLabel,
  });

  final String category;
  final String? folder;
  final List<ReportJson> items;
  final String periodLabel;

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  /// Where the printed sheet is read off, exactly as on the reports tab:
  /// what is on screen is what comes out of the printer.
  BuildContext? _paper;

  Future<void> _print() async {
    final l10n = l10nOfRead(context);
    final body = _paper;
    final blocks = body == null || !body.mounted
        ? const <PaperBlock>[]
        : harvestPaper(body);
    if (blocks.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.reportPrintNothing)));
      return;
    }
    final cafe = context.read<SetupProvider>().branchName ?? '';
    final who = context.read<AuthProvider>().user?.username;
    final lang = context.read<LanguageProvider>().lang;
    final title = widget.folder == null
        ? widget.category
        : '${widget.folder} · ${widget.category}';
    final paper = await Paper.load();
    if (!mounted) return;
    await showPaperPreview(
      context,
      title: title,
      fileName: 'otchet.pdf',
      document: () => reportPdf(
        paper: paper,
        title: title,
        cafe: cafe,
        blocks: blocks,
        period: widget.periodLabel,
        printedBy: who,
        locale: lang,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final lang = LanguageProvider.instance.lang;
    final items = widget.items;
    final revenue = rpSum(items, 'revenue');

    final g = GlassLayout.of(context);
    void back() => Navigator.of(context).maybePop();

    return Padding(
      padding: EdgeInsets.fromLTRB(g.screenPad, 0, g.screenPad, g.screenPad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Заголовок — отдельным текстом (не одной строкой с подписью,
          // как в общей полосе): его находят по названию категории.
          SizedBox(
            height: AppLayout.headerHeight,
            child: Row(
              children: [
                GlassBackButton(label: l10n.repGlassAllDishes, onPressed: back),
                const SizedBox(width: 14),
                Flexible(
                  child: Text(
                    widget.category,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.title.copyWith(color: AppColors.ink),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    rpScreenText(
                      widget.folder == null
                          ? widget.periodLabel
                          : '${widget.folder} · ${widget.periodLabel}',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyle.label.copyWith(
                      color: AppColors.ink2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: AppSpace.g3),
                    child: Builder(
                      builder: (context) {
                        _paper = context;
                        return RpBody(
                          children: [
                            RpKpiGrid(
                              children: [
                                RpKpi(
                                  label: l10n.rpDishRevenue,
                                  value: rpMoney(revenue),
                                  hint: l10n.rpAfterLineDiscounts,
                                ),
                                RpKpi(
                                  label: l10n.rpPortionsSold,
                                  value: '${rpSum(items, 'qty').round()}',
                                ),
                                RpKpi(
                                  label: l10n.rpDishesSold,
                                  value: '${items.length}',
                                ),
                                RpKpi(
                                  label: l10n.rpLineDiscounts,
                                  value: rpMoney(rpSum(items, 'discount')),
                                ),
                              ],
                            ),
                            RpPanel(
                              title: l10n.rpDishes,
                              child: RpTable(
                                empty: l10n.rpNoSales,
                                columns: [
                                  const RpCol('ABC', flex: 1, width: 64),
                                  RpCol(l10n.rpDish, flex: 4),
                                  RpCol(l10n.rpQty, numeric: true),
                                  RpCol(l10n.rpOrders, numeric: true),
                                  RpCol(l10n.rpAvgPrice, numeric: true),
                                  RpCol(l10n.reportDiscounts, numeric: true),
                                  RpCol(l10n.reportTurnover, numeric: true),
                                  RpCol(l10n.rpShare, numeric: true),
                                ],
                                rows: [
                                  for (final r in items)
                                    [
                                      DsBadge(
                                        label: r.s('abc') ?? '—',
                                        tone: switch (r.s('abc')) {
                                          'A' => DsTone.success,
                                          'B' => DsTone.warning,
                                          _ => DsTone.neutral,
                                        },
                                      ),
                                      RpTwoLine(
                                        r.name(lang),
                                        r.s('kind') == 'COMBO'
                                            ? l10n.rpCombo
                                            : null,
                                        bold: true,
                                      ),
                                      '${r.i('qty')}',
                                      '${r.i('orders')}',
                                      rpMoney(r.n('avgPrice')),
                                      r.n('discount') > 0
                                          ? rpMoney(r.n('discount'))
                                          : '—',
                                      RpStrong(rpMoney(r.n('revenue'))),
                                      // Of the category, not of the whole report:
                                      // this screen is about what sells inside it.
                                      revenue == 0
                                          ? '—'
                                          : '${(r.n('revenue') / revenue * 100).toStringAsFixed(1)}%',
                                    ],
                                ],
                                totals: [
                                  null,
                                  l10n.rpTotal,
                                  '${rpSum(items, 'qty').round()}',
                                  null,
                                  null,
                                  rpMoney(rpSum(items, 'discount')),
                                  rpMoney(revenue),
                                  null,
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.g4),
                SizedBox(
                  width: g.actionTileWideWidth,
                  child: GlassActionColumn(
                    bottom: GlassActionTile.wide(
                      label: l10n.repGlassBack,
                      icon: Icons.arrow_back,
                      onPressed: back,
                    ),
                    children: [
                      GlassActionTile.wide(
                        label: l10n.reportPrint,
                        icon: Icons.print_outlined,
                        onPressed: _print,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
