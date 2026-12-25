import 'dart:async';

import 'package:flutter/material.dart';
import 'glass_icons.dart';

import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import 'glass_surface.dart';

/// Верхняя полоса экрана, 60 px: слева возврат и заголовок с подзаголовком,
/// справа — то, что экран хочет держать на виду (смена, связь, часы).
///
/// Своей заливки у полосы нет: она лежит прямо на сиянии. Левый верхний
/// угол — для заголовка; рабочие кнопки экрана стоят не здесь, а в правой
/// колонке (`GlassActionColumn`).
class GlassTopBar extends StatelessWidget {
  const GlassTopBar({
    super.key,
    required this.title,
    this.subtitle,
    this.backLabel,
    this.onBack,
    this.actions = const [],
    this.height = AppLayout.headerHeight,
    this.padding = EdgeInsets.zero,
  });

  final String title;

  /// Второй текст в ту же строку: «Основной зал · занято 9 из 20».
  final String? subtitle;

  /// Подпись кнопки возврата: «Столы», «К заказу». Кнопка есть, если задан
  /// [onBack].
  final String? backLabel;
  final VoidCallback? onBack;

  /// Справа, слева направо, с зазором 10 px.
  final List<Widget> actions;
  final double height;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: padding,
      child: Row(
        children: [
          if (onBack != null) ...[
            GlassBackButton(label: backLabel, onPressed: onBack),
            const SizedBox(width: 14),
          ],
          // Одной строкой: заголовок целиком, подзаголовок — в оставшееся
          // место, и многоточие съедает сначала его.
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: title,
                    style: AppStyle.title.copyWith(color: AppColors.ink),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const WidgetSpan(child: SizedBox(width: 14)),
                    TextSpan(
                      text: subtitle,
                      style: AppStyle.label.copyWith(
                        color: AppColors.ink2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          for (final action in actions) ...[const SizedBox(width: 10), action],
        ],
      ),
    );
  }
}

/// Кнопка возврата в верхней полосе: стрелка и куда вернёмся. 44 px.
class GlassBackButton extends StatelessWidget {
  const GlassBackButton({super.key, this.label, this.onPressed, this.blur});

  final String? label;
  final VoidCallback? onPressed;
  final bool? blur;

  @override
  Widget build(BuildContext context) {
    final tooltip =
        label ?? MaterialLocalizations.of(context).backButtonTooltip;
    return Semantics(
      button: true,
      label: label == null ? tooltip : null,
      child: GlassSurface(
        radius: 22,
        height: AppLayout.touchMin,
        blur: blur,
        onTap: onPressed,
        padding: EdgeInsets.only(left: 12, right: label == null ? 12 : 16),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const GlassGlyph.of(
              Icons.arrow_back,
              size: 20,
              color: AppColors.ink,
            ),
            if (label != null) ...[
              const SizedBox(width: 8),
              Text(
                label!,
                maxLines: 1,
                style: AppStyle.body.copyWith(color: AppColors.ink),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Точка состояния с подписью: «● На связи».
class GlassStatusDot extends StatelessWidget {
  const GlassStatusDot({super.key, required this.label, required this.color});

  final String label;

  /// Цвет точки: [AppColors.ok] — на связи, [AppColors.tintInk] — нет.
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppStyle.label.copyWith(
              color: AppColors.ink2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

/// Часы в верхней полосе: время устройства, часы и минуты.
///
/// Обновляются раз в минуту, на её границе. [now] подменяют в тестах.
class GlassClock extends StatefulWidget {
  const GlassClock({super.key, this.now});

  final DateTime Function()? now;

  @override
  State<GlassClock> createState() => _GlassClockState();
}

class _GlassClockState extends State<GlassClock> {
  Timer? _timer;
  late DateTime _time;

  DateTime _now() => (widget.now ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _time = _now();
    _schedule();
  }

  void _schedule() {
    final now = _now();
    final toNextMinute = Duration(
      seconds: 60 - now.second,
      milliseconds: -now.millisecond,
    );
    _timer = Timer(toNextMinute + const Duration(milliseconds: 50), () {
      if (!mounted) return;
      setState(() => _time = _now());
      _schedule();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hh = _time.hour.toString().padLeft(2, '0');
    final mm = _time.minute.toString().padLeft(2, '0');
    return Text(
      '$hh:$mm',
      maxLines: 1,
      style: AppStyle.body.copyWith(
        color: AppColors.ink,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}
