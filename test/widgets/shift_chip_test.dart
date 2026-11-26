import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/shift/shift_bloc.dart';
import 'package:tap_console/blocs/shift/shift_state.dart';
import 'package:tap_console/models/shift.dart';
import 'package:tap_console/l10n/app_localizations.dart';
import 'package:tap_console/models/models.dart';
import 'package:tap_console/providers/auth_provider.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/widgets/shift_status_chip.dart';

/// Смена — одной плашкой.
///
/// Их было две: бейдж «Смена открыта» и красная кнопка «Закрыть смену»
/// рядом. Две плашки об одном и том же съедали полшапки и читались как
/// разные вещи.
class _Shift extends ShiftBloc {
  _Shift(this._seed);

  final ShiftState _seed;

  @override
  ShiftState get state => _seed;
}

class _Auth extends AuthProvider {
  _Auth({required this.mayClose});

  final bool mayClose;

  @override
  AuthUser? get user => AuthUser(
    id: 'u1',
    phone: '+99312000001',
    username: 'cashier',
    roleId: 'r1',
    roleName: 'CASHIER',
    branchId: 'b1',
    mustChangePin: false,
    permissions: [if (mayClose) AppPermissions.shiftsClose],
  );
}

Future<void> _pump(
  WidgetTester tester, {
  bool isOpen = true,
  bool mayClose = true,
}) async {
  LanguageProvider.instance.setLanguage('ru');

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<LanguageProvider>.value(
          value: LanguageProvider.instance,
        ),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => _Auth(mayClose: mayClose),
        ),
        BlocProvider<ShiftBloc>(
          create: (_) => _Shift(
            ShiftState(
              currentShift: Shift(
                id: 's1',
                branchId: 'b1',
                openedBy: 'u1',
                openedAt: DateTime(2026, 11, 26, 9),
                openingCash: 0,
                status: isOpen ? 'OPEN' : 'CLOSED',
              ),
            ),
          ),
        ),
      ],
      child: MaterialApp(
        locale: const Locale('ru'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: Align(alignment: Alignment.topRight, child: ShiftStatusChip()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('одна плашка, а не плашка и кнопка рядом', (tester) async {
    await _pump(tester);

    expect(find.text('Смена открыта'), findsOneWidget);
    expect(find.text('Закрыть смену'), findsNothing);
  });

  testWidgets('нажатие ведёт в тот же диалог, что вела кнопка', (tester) async {
    // Случайным касанием смену не закрыть: диалог спрашивает про наличные.
    await _pump(tester);

    await tester.tap(find.text('Смена открыта'));
    await tester.pumpAndSettle();

    expect(find.text('Закрыть смену'), findsWidgets);
  });

  testWidgets('кому смену трогать нельзя, видит состояние, но не нажимает', (
    tester,
  ) async {
    // Состояние смены не секрет: оно объясняет, почему касса не принимает
    // заказы.
    await _pump(tester, mayClose: false);

    expect(find.text('Смена открыта'), findsOneWidget);

    await tester.tap(find.text('Смена открыта'));
    await tester.pumpAndSettle();

    expect(find.text('Закрыть смену'), findsNothing);
  });
}
