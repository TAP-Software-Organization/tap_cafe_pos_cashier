import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Полоса, которую листают вбок, — и которую на кассе листают мышью.
///
/// Полоса лежит боком, а колесо мыши крутится вертикально. Горизонтальная
/// прокрутка берёт из события колеса только горизонтальный сдвиг — которого
/// у обычного колеса нет, — и полоса не отзывалась на него ничем. Тащить её
/// мышью тоже нельзя: на десктопе Flutter мышь к прокрутке не пускает,
/// потому что там для этого есть полоса прокрутки, которой у нас нет.
///
/// Вместе это значило, что на кассе под Windows всё, что не поместилось в
/// ширину — разделы меню, фильтры заказов, — было недостижимо вовсе. На
/// планшете того же не замечали: там листают пальцем.
///
/// Отдаёт контроллер наружу: полоса остаётся обычным
/// `SingleChildScrollView` или `ListView`, а этот виджет только добавляет ей
/// два способа двигаться.
class SideScroll extends StatefulWidget {
  const SideScroll({super.key, required this.builder});

  final Widget Function(BuildContext context, ScrollController controller)
  builder;

  @override
  State<SideScroll> createState() => SideScrollState();
}

class SideScrollState extends State<SideScroll> {
  final ScrollController controller = ScrollController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  /// Колесо мыши: вертикальный сдвиг — в ход полосы.
  ///
  /// Горизонтальный сдвиг (тачпад, наклон колеса) не трогаем: его прокрутка
  /// разбирает сама, и вмешаться значило бы сдвинуть полосу дважды.
  void _onPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    if (event.scrollDelta.dx != 0 || event.scrollDelta.dy == 0) return;
    if (!controller.hasClients) return;
    final position = controller.position;
    final target = (position.pixels + event.scrollDelta.dy).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (target == position.pixels) return;
    controller.jumpTo(target);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerSignal: _onPointerSignal,
      child: ScrollConfiguration(
        // Мышью полосу можно тащить, как пальцем на планшете: на кассе
        // пальца нет.
        behavior: ScrollConfiguration.of(context).copyWith(
          dragDevices: {
            PointerDeviceKind.touch,
            PointerDeviceKind.stylus,
            PointerDeviceKind.mouse,
            PointerDeviceKind.trackpad,
          },
        ),
        child: widget.builder(context, controller),
      ),
    );
  }
}
