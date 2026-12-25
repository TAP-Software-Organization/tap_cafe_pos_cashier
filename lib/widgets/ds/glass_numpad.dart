import 'package:flutter/material.dart';
import 'glass_icons.dart';

import '../../utils/colors.dart';
import '../../utils/style.dart';
import '../../utils/tokens.dart';
import 'glass_surface.dart';

/// Цифровая панель: 7 8 9 / 4 5 6 / 1 2 3 / [левая] 0 ⌫.
///
/// Суммы, количество и телефон набирают ею, а не клавиатурой. Клавиши —
/// стеклянные плитки 86 px (на экране оплаты) с цифрой 26 px.
///
/// Два способа подключить:
///  * дать [controller] — панель сама дописывает и стирает в нём, курсор
///    держит в конце;
///  * слушать [onKey] и [onBackspace] и вести значение самому (сумма с
///    копейками, у которой свои правила).
///
/// Можно и то и другое: колбэки вызываются после правки контроллера.
class GlassNumpad extends StatelessWidget {
  const GlassNumpad({
    super.key,
    this.controller,
    this.onKey,
    this.onBackspace,
    this.onClear,
    this.leftKey = '00',
    this.keyHeight = AppLayout.actionTileHeight,
    this.gap = AppSpace.g4,
    this.maxLength,
    this.backspaceLabel = 'Backspace',
    this.blur,
  });

  final TextEditingController? controller;

  /// Нажата клавиша с цифрой или [leftKey]; приходит то, что на ней
  /// написано.
  final ValueChanged<String>? onKey;
  final VoidCallback? onBackspace;

  /// Долгое нажатие на «стереть» — очистить всё.
  final VoidCallback? onClear;

  /// Левая нижняя клавиша: `'00'`, `','` или `'.'`. Null — пустое место.
  final String? leftKey;
  final double keyHeight;
  final double gap;

  /// Больше стольких знаков [controller] не принимает.
  final int? maxLength;

  /// Имя клавиши «стереть» для чтения с экрана.
  final String backspaceLabel;
  final bool? blur;

  void _press(String key) {
    final c = controller;
    if (c != null) {
      final next = c.text + key;
      if (maxLength == null || next.characters.length <= maxLength!) {
        c.value = TextEditingValue(
          text: next,
          selection: TextSelection.collapsed(offset: next.length),
        );
      }
    }
    onKey?.call(key);
  }

  void _backspace() {
    final c = controller;
    if (c != null && c.text.isNotEmpty) {
      final next = c.text.characters.skipLast(1).toString();
      c.value = TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: next.length),
      );
    }
    onBackspace?.call();
  }

  void _clear() {
    controller?.clear();
    onClear?.call();
  }

  @override
  Widget build(BuildContext context) {
    Widget key(String label) => Expanded(
      child: _NumKey(
        height: keyHeight,
        blur: blur,
        onTap: () => _press(label),
        child: Text(
          label,
          style: AppStyle.h3Medium.copyWith(
            fontSize: 26,
            height: 1,
            color: AppColors.ink,
          ),
        ),
      ),
    );

    Widget row(List<Widget> keys) => Row(
      children: [
        for (var i = 0; i < keys.length; i++) ...[
          if (i > 0) SizedBox(width: gap),
          keys[i],
        ],
      ],
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        row([key('7'), key('8'), key('9')]),
        SizedBox(height: gap),
        row([key('4'), key('5'), key('6')]),
        SizedBox(height: gap),
        row([key('1'), key('2'), key('3')]),
        SizedBox(height: gap),
        row([
          if (leftKey != null)
            key(leftKey!)
          else
            Expanded(child: SizedBox(height: keyHeight)),
          key('0'),
          Expanded(
            child: Semantics(
              button: true,
              label: backspaceLabel,
              child: _NumKey(
                height: keyHeight,
                blur: blur,
                onTap: _backspace,
                onLongPress: (controller != null || onClear != null)
                    ? _clear
                    : null,
                child: const GlassGlyph.of(
                  Icons.backspace_outlined,
                  size: 26,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
        ]),
      ],
    );
  }
}

class _NumKey extends StatelessWidget {
  const _NumKey({
    required this.height,
    required this.onTap,
    required this.child,
    this.onLongPress,
    this.blur,
  });

  final double height;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Widget child;
  final bool? blur;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      radius: AppRadius.tile,
      height: height,
      blur: blur,
      onTap: onTap,
      onLongPress: onLongPress,
      child: Center(child: child),
    );
  }
}
