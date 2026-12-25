import 'package:flutter/material.dart';

import '../../l10n/app_l10n.dart';
import '../../models/report_json.dart';
import '../../providers/language_provider.dart';
import '../../utils/api_error_message.dart';
import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import '../../widgets/ds/ds.dart';

/// Small pieces shared by the tabs of «Бухгалтерия».

/// A category's name in the till's language (`nameRu` / `nameTm` / `nameEn`),
/// else the base name.
String accName(ReportJson c) {
  final lang = LanguageProvider.instance.lang;
  final pick = switch (lang) {
    'ru' => c.s('nameRu'),
    'tm' || 'tk' => c.s('nameTm'),
    'en' => c.s('nameEn'),
    _ => null,
  };
  return pick ?? c.s('name') ?? c.s('nameRu') ?? c.s('nameTm') ?? '';
}

/// `2026-12-09` → `09.12.2026`.
String accDayLabel(String? ymd) {
  if (ymd == null || ymd.length < 10) return ymd ?? '';
  return '${ymd.substring(8, 10)}.${ymd.substring(5, 7)}.${ymd.substring(0, 4)}';
}

/// `2026-12` → `12.2026`.
String accMonthLabel(String? ym) {
  if (ym == null || ym.length < 7) return ym ?? '';
  return '${ym.substring(5, 7)}.${ym.substring(0, 4)}';
}

/// `09.12.2026` from a field → `2026-12-09`; null when it is no date.
String? accParseDay(String field) {
  final m = RegExp(r'^\s*(\d{1,2})\.(\d{1,2})\.(\d{4})\s*$').firstMatch(field);
  if (m == null) return null;
  final d = int.parse(m[1]!), mo = int.parse(m[2]!), y = int.parse(m[3]!);
  final date = DateTime(y, mo, d);
  if (date.year != y || date.month != mo || date.day != d) return null;
  return '$y-${mo.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
}

/// `12.2026` from a field → `2026-12`; null when it is no month.
String? accParseMonth(String field) {
  final m = RegExp(r'^\s*(\d{1,2})\.(\d{4})\s*$').firstMatch(field);
  if (m == null) return null;
  final mo = int.parse(m[1]!), y = int.parse(m[2]!);
  if (mo < 1 || mo > 12) return null;
  return '$y-${mo.toString().padLeft(2, '0')}';
}

/// A sum typed with a comma or a dot; null when it is no positive amount.
double? accParseAmount(String field) {
  final v = double.tryParse(
    field.trim().replaceAll(',', '.').replaceAll(' ', ''),
  );
  return v == null || v <= 0 ? null : v;
}

/// Loads one answer of the box and draws it; says «update the box» for an
/// older box (box 1.1.26 on), the box's own words for a refusal.
class AccLoader extends StatefulWidget {
  const AccLoader({
    super.key,
    required this.load,
    required this.reloadKey,
    required this.builder,
    this.onReady,
    this.onLoading,
  });

  final Future<ReportJson> Function() load;
  final Object reloadKey;
  final Widget Function(BuildContext context, ReportJson data) builder;

  /// Есть ли на экране сам раздел (true) или крутилка и ошибка (false).
  final ValueChanged<bool>? onReady;

  /// Идёт ли запрос к боксу. Пока он идёт, на экране могут стоять прежние
  /// данные — действия над ними на это время выключают. Зовётся до
  /// перерисовки раздела и из initState, поэтому слушатель только
  /// запоминает значение, без setState.
  final ValueChanged<bool>? onLoading;

  @override
  State<AccLoader> createState() => _AccLoaderState();
}

class _AccLoaderState extends State<AccLoader> {
  ReportJson? _data;
  Object? _error;
  bool _loading = true;
  int _ask = 0;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void didUpdateWidget(AccLoader old) {
    super.didUpdateWidget(old);
    if (old.reloadKey != widget.reloadKey) _fetch();
  }

  Future<void> _fetch() async {
    final ask = ++_ask;
    widget.onLoading?.call(true);
    setState(() {
      _loading = true;
      _error = null;
    });
    // Сообщаем после кадра: нас зовут из initState и didUpdateWidget, а
    // слушатель перерисовывает плитку.
    final shown = _data != null;
    Future.microtask(() {
      if (mounted && ask == _ask) widget.onReady?.call(shown);
    });
    try {
      final data = await widget.load();
      if (!mounted || ask != _ask) return;
      widget.onLoading?.call(false);
      setState(() {
        _data = data;
        _loading = false;
      });
      widget.onReady?.call(true);
    } catch (e) {
      if (!mounted || ask != _ask) return;
      widget.onLoading?.call(false);
      setState(() {
        _error = e;
        _loading = false;
      });
      widget.onReady?.call(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    if (error != null) return AccProblem(error: error, onRetry: _fetch);
    final data = _data;
    if (data == null) {
      return const Padding(
        padding: EdgeInsets.all(AppSpace.s10),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.builder(context, data),
        if (_loading)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(minHeight: 2),
          ),
      ],
    );
  }
}

class AccProblem extends StatelessWidget {
  const AccProblem({super.key, required this.error, this.onRetry});

  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = l10nOf(context);
    final tooOld = error is BoxTooOld;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: GlassSurface(
            blur: false,
            padding: const EdgeInsets.all(AppSpace.g8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GlassGlyph.of(
                  tooOld ? Icons.system_update_alt : Icons.error_outline,
                  size: 36,
                  color: tooOld ? AppColors.waitInk : AppColors.tintInk,
                ),
                const SizedBox(height: AppSpace.g5),
                Text(
                  tooOld ? l10n.accBoxTooOldTitle : l10n.rpLoadFailed,
                  textAlign: TextAlign.center,
                  style: AppStyle.sum.copyWith(color: AppColors.ink),
                ),
                const SizedBox(height: AppSpace.g3),
                Text(
                  tooOld ? l10n.accBoxTooOldBody : apiErrorMessage(error),
                  textAlign: TextAlign.center,
                  style: AppStyle.label.copyWith(color: AppColors.ink2),
                ),
                if (!tooOld && onRetry != null) ...[
                  const SizedBox(height: AppSpace.g6),
                  GlassPill(
                    label: l10n.reportRefresh,
                    icon: Icons.refresh,
                    tone: GlassPillTone.strong,
                    onPressed: onRetry,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A grey line of explanation under a section's head.
class AccNote extends StatelessWidget {
  const AccNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.g5),
    child: Text(text, style: AppStyle.caption.copyWith(color: AppColors.ink2)),
  );
}

/// «Добавить» в правой колонке вкладки: кнопка стоит в оболочке, а форму
/// открывает раздел — он знает, что добавляют.
class AccAddSignal extends ChangeNotifier {
  /// Раздел загрузился и добавлять есть куда. Пока он грузится в первый раз
  /// или показывает ошибку, плитка выключена — как раньше, когда кнопка
  /// стояла внутри раздела и без него не рисовалась.
  final ready = ValueNotifier<bool>(false);

  void fire() => notifyListeners();

  @override
  void dispose() {
    ready.dispose();
    super.dispose();
  }
}

/// Плитка правой колонки, которую ставит сам раздел: действие над тем, что
/// в нём выбрано («Выплатить» выбранному сотруднику).
class AccTile {
  const AccTile({
    required this.id,
    required this.label,
    required this.icon,
    this.onPressed,
    this.primary = false,
    this.sub,
  });

  /// Имя для ключа плитки: `acc-tile-<id>`.
  final String id;
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool primary;

  /// Вторая строка плитки: над кем действие («Аманов Мерет»).
  final String? sub;
}

/// Плитки раздела для правой колонки вкладки. Раздел кладёт их после
/// кадра; вкладка очищает, когда раздел сменился.
class AccTileSlot extends ValueNotifier<List<AccTile>> {
  AccTileSlot() : super(const []);

  /// Подсказка над плитками, когда действовать не над кем («Выберите
  /// сотрудника в списке»). Раздел ставит её вместе с плитками.
  String? hint;

  void put(List<AccTile> tiles, {String? hint}) {
    this.hint = hint;
    value = tiles;
  }
}

/// Слушает [AccAddSignal] для раздела и зовёт [onAdd].
class AccAddListener extends StatefulWidget {
  const AccAddListener({
    super.key,
    required this.signal,
    required this.onAdd,
    required this.child,
  });

  final AccAddSignal? signal;
  final VoidCallback onAdd;
  final Widget child;

  @override
  State<AccAddListener> createState() => _AccAddListenerState();
}

class _AccAddListenerState extends State<AccAddListener> {
  void _fired() => widget.onAdd();

  @override
  void initState() {
    super.initState();
    widget.signal?.addListener(_fired);
  }

  @override
  void didUpdateWidget(AccAddListener old) {
    super.didUpdateWidget(old);
    if (old.signal != widget.signal) {
      old.signal?.removeListener(_fired);
      widget.signal?.addListener(_fired);
    }
  }

  @override
  void dispose() {
    widget.signal?.removeListener(_fired);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Asks yes/no before something that changes the books.
Future<bool> accConfirm(
  BuildContext context,
  String question,
  String action,
) async {
  final l10n = l10nOfRead(context);
  final yes = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      content: Text(question),
      actions: [
        DsButton(
          label: l10n.cancel,
          variant: DsButtonVariant.ghost,
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
        DsButton.primary(
          label: action,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
      ],
    ),
  );
  return yes ?? false;
}

/// Shows what the box said when a change was refused.
void accToast(BuildContext context, Object error) {
  ScaffoldMessenger.maybeOf(
    context,
  )?.showSnackBar(SnackBar(content: Text(apiErrorMessage(error))));
}
