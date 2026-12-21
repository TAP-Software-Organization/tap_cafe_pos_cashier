import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/utils/photo_decode.dart';

void main() {
  Future<int> widthFor(
    WidgetTester tester,
    double logical,
    double ratio,
  ) async {
    late int got;
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(devicePixelRatio: ratio),
        child: Builder(
          builder: (context) {
            got = photoDecodeWidth(context, logical);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    return got;
  }

  testWidgets('плитка 48 не разворачивает снимок целиком', (tester) async {
    expect(await widthFor(tester, 48, 1), 128);
    expect(await widthFor(tester, 48, 1.5), 256);
  });

  testWidgets('карточка меню остаётся чёткой при масштабе 150%', (
    tester,
  ) async {
    // Карточка не шире 260 точек: на экране это 390 пикселей.
    expect(await widthFor(tester, 130, 1.5), greaterThanOrEqualTo(390));
  });

  testWidgets('больше потолка не просим', (tester) async {
    expect(await widthFor(tester, 4000, 2), 1600);
  });
}
