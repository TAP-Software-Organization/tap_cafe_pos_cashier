import 'dart:math' as math;

import 'package:baytown_admin/utils/colors.dart';
import 'package:baytown_admin/widgets/ds/ds.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

void main() {
  group('DsButton', () {
    testWidgets('a null callback makes the button inert and greys it out', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(const DsButton.primary(label: 'Pay', onPressed: null)),
      );

      final label = tester.widget<Text>(find.text('Pay'));
      expect(label.style?.color, AppColors.textDisabled);

      // Tapping must not throw, and must not reach an onTap.
      await tester.tap(find.byType(DsButton));
      await tester.pump();
    });

    testWidgets('busy swallows taps even with a callback attached', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(
          DsButton.primary(label: 'Pay', busy: true, onPressed: () => taps++),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(DsButton));
      await tester.pump();
      expect(taps, 0);
    });

    testWidgets('a long label ellipsises instead of overflowing', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          const SizedBox(
            width: 120,
            child: DsButton(
              label: 'Прикрепить официанта к этому столу',
              expand: true,
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      final label = tester.widget<Text>(
        find.text('Прикрепить официанта к этому столу'),
      );
      expect(label.overflow, TextOverflow.ellipsis);
      expect(label.maxLines, 1);
    });
  });

  group('DsSwitch', () {
    testWidgets('reports the flipped value, not the current one', (
      tester,
    ) async {
      bool? reported;
      await tester.pumpWidget(
        _host(DsSwitch(value: false, onChanged: (v) => reported = v)),
      );

      await tester.tap(find.byType(DsSwitch));
      await tester.pumpAndSettle();
      expect(reported, isTrue);
    });

    testWidgets('a null callback leaves it read-only', (tester) async {
      await tester.pumpWidget(
        _host(const DsSwitch(value: true, onChanged: null)),
      );

      await tester.tap(find.byType(DsSwitch));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('DsSegment', () {
    testWidgets('picking an item reports its value', (tester) async {
      String? picked;
      await tester.pumpWidget(
        _host(
          DsSegment<String>(
            value: 'all',
            items: const [
              DsSegmentItem(value: 'all', label: 'All'),
              DsSegmentItem(value: 'open', label: 'OPEN'),
            ],
            onChanged: (v) => picked = v,
          ),
        ),
      );

      await tester.tap(find.text('OPEN'));
      await tester.pump();
      expect(picked, 'open');
    });

    testWidgets('the selected item carries the brand fill', (tester) async {
      // It used to be a white pill on a grey track; the track blended into the
      // page and the selection did not read as chosen.
      await tester.pumpWidget(
        _host(
          DsSegment<String>(
            value: 'all',
            items: const [
              DsSegmentItem(value: 'all', label: 'All'),
              DsSegmentItem(value: 'open', label: 'OPEN'),
            ],
            onChanged: (_) {},
          ),
        ),
      );

      final materials = tester
          .widgetList<Material>(find.byType(Material))
          .map((m) => m.color)
          .toList();
      expect(materials, contains(AppColors.backgroundBrand));
    });

    testWidgets('an unselected item keeps its own tint', (tester) async {
      await tester.pumpWidget(
        _host(
          DsSegment<String>(
            value: 'all',
            items: const [
              DsSegmentItem(value: 'all', label: 'All'),
              DsSegmentItem(
                value: 'cancelled',
                label: 'CANCELLED',
                color: AppColors.textError,
              ),
            ],
            onChanged: (_) {},
          ),
        ),
      );

      expect(
        tester.widget<Text>(find.text('CANCELLED')).style?.color,
        AppColors.textError,
      );
      // The selected one drops the tint and goes white on the brand fill, so
      // it reads as "current", not "red".
      expect(
        tester.widget<Text>(find.text('All')).style?.color,
        AppColors.textOnBrand,
      );
    });

    testWidgets('too many items scroll rather than overflow', (tester) async {
      await tester.pumpWidget(
        _host(
          SizedBox(
            width: 200,
            child: DsSegment<int>(
              value: 0,
              items: List.generate(
                6,
                (i) => DsSegmentItem(value: i, label: 'Фильтр $i'),
              ),
              onChanged: (_) {},
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
    });
  });

  group('palette', () {
    test('every text tone clears AA on the surface it sits on', () {
      // The source design paired small text with soft fills at 2–3:1
      // throughout. This is the guard against drifting back.
      final pairs = <String, (Color, Color)>{
        'body on white': (AppColors.textPrimary, AppColors.backgroundTertiary),
        'secondary on white': (
          AppColors.textSecondary,
          AppColors.backgroundTertiary,
        ),
        'metadata on white': (
          AppColors.textTertiary,
          AppColors.backgroundTertiary,
        ),
        'metadata on the page': (
          AppColors.textTertiary,
          AppColors.backgroundDefault,
        ),
        'brand text on white': (
          AppColors.textBrand,
          AppColors.backgroundTertiary,
        ),
      };

      for (final entry in pairs.entries) {
        final (fg, bg) = entry.value;
        expect(_contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: entry.key);
      }
    });

    test('white on the brand fill is the one pair that does not', () {
      // Stated rather than hidden. The guest tablet handoff sets the brand
      // fill to #FA7319 and accepts white on it for large, bold labels on
      // solid buttons; the console follows so the two apps are not two
      // different oranges. It measures 2.79:1 — under AA at any size, and
      // under the 3:1 large-text bar too.
      //
      // The trade is bounded: everything else above still has to clear AA,
      // and small orange text on white uses `textBrand` (#B75310, 4.93:1),
      // which the pair above keeps guarded. If this ever reads as a mistake,
      // put `backgroundBrand` back to `primary800` and delete this test —
      // nothing else has to change.
      final measured = _contrast(
        AppColors.textOnBrand,
        AppColors.backgroundBrand,
      );
      expect(measured, closeTo(2.79, 0.01));
    });
  });

  group('DsBadge', () {
    testWidgets('every tone reaches AA against its own fill', (tester) async {
      // Guards the contrast fix: the source design paired e.g. #1FC16B text
      // with a 12%-green fill, which measures 2.13:1.
      for (final tone in DsTone.values) {
        expect(
          _contrast(tone.foreground, tone.fill),
          greaterThanOrEqualTo(4.5),
          reason: 'tone $tone',
        );
      }
    });

    testWidgets('a dot badge renders the label and the dot', (tester) async {
      await tester.pumpWidget(
        _host(
          const DsBadge(
            label: 'Смена открыта',
            tone: DsTone.success,
            showDot: true,
          ),
        ),
      );

      expect(find.text('Смена открыта'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}
