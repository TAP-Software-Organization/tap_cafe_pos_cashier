import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:baytown_admin/utils/colors.dart';
import 'package:baytown_admin/utils/style.dart';
import 'package:baytown_admin/widgets/buttons.dart';

/// The label has to stay readable whatever fill a caller picks. A white label
/// on a white button is invisible, and a near-black one on the brand orange is
/// unreadable — both have shipped.
void main() {
  Future<Color?> labelColour(WidgetTester tester, Widget button) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: button)));
    return tester.widget<Text>(find.byType(Text)).style?.color;
  }

  group('label colour', () {
    testWidgets('is dark on a light fill the caller chose', (tester) async {
      expect(
        await labelColour(
          tester,
          BistroButton(
            onPressed: () {},
            text: 'Edit',
            style: AppStyle.b1Semibold,
            color: AppColors.backgroundDefault,
          ),
        ),
        AppColors.textPrimary,
      );
    });

    testWidgets('is white on a dark fill the caller chose', (tester) async {
      expect(
        await labelColour(
          tester,
          BistroButton(
            onPressed: () {},
            text: 'Delete',
            style: AppStyle.b1Semibold,
            color: AppColors.textError,
          ),
        ),
        AppColors.textOnBrand,
      );
    });

    testWidgets('is white on the brand fill, which is the default', (tester) async {
      expect(
        await labelColour(
          tester,
          BistroButton(onPressed: () {}, text: 'Save', style: AppStyle.b3Semibold),
        ),
        AppColors.textOnBrand,
      );
    });

    testWidgets('keeps a colour the caller put in the style', (tester) async {
      // A destructive action on a soft fill wants its red, not a contrast
      // guess.
      expect(
        await labelColour(
          tester,
          BistroButton(
            onPressed: () {},
            text: 'Delete',
            style: AppStyle.b1Semibold.copyWith(color: AppColors.textError),
            color: AppColors.backgroundErrorSoft,
          ),
        ),
        AppColors.textError,
      );
    });

    testWidgets('lets an explicit textColor win over everything', (tester) async {
      expect(
        await labelColour(
          tester,
          BistroButton(
            onPressed: () {},
            text: 'Edit',
            style: AppStyle.b1Semibold.copyWith(color: AppColors.textError),
            color: AppColors.backgroundDefault,
            textColor: AppColors.textBlack,
          ),
        ),
        AppColors.textBlack,
      );
    });

    testWidgets('primary stays white and secondary stays dark', (tester) async {
      expect(
        await labelColour(
          tester,
          BistroButton.primary(onPressed: () {}, text: 'Save'),
        ),
        AppColors.textOnBrand,
      );
      expect(
        await labelColour(
          tester,
          BistroButton.secondary(onPressed: () {}, text: 'Cancel'),
        ),
        AppColors.textPrimary,
      );
    });
  });
}
