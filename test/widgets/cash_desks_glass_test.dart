import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/shift/shift_bloc.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/services/cash_movements_api_service.dart';
import 'package:tap_console/widgets/cash_desks_sheet.dart';

import '../support/pay_glass_support.dart';
import '../support/shift_glass_support.dart';

/// «Кассы и переводы» в «Стекле»: занятая «Принять» и запись маршрута.

class _Api extends CashMovementsApiService {
  _Api() : super(authService: null);

  final decided = <(String, String)>[];
  final gate = Completer<void>();

  @override
  Future<CashDesks> desks() async => const CashDesks(
    drawerBalance: 4785.5,
    desks: [
      CashDesk(
        id: 'safe',
        name: 'Сейф',
        holderName: 'Мерет',
        mine: true,
        balance: 12450,
      ),
    ],
  );

  @override
  Future<List<CashTransfer>> transfers({
    String? status,
    int limit = 100,
  }) async => const [
    CashTransfer(
      id: 't1',
      amount: 3200,
      status: 'PENDING',
      toDeskId: 'safe',
      fromName: null,
      toName: 'Сейф',
      createdByName: 'Айна',
      decidedByName: 'Мерет',
      canDecide: true,
    ),
  ];

  @override
  Future<CashTransfer> decide(String id, String action) async {
    decided.add((id, action));
    await gate.future;
    return const CashTransfer(id: 't1', amount: 3200, status: 'ACCEPTED');
  }
}

void main() {
  testWidgets('«Принять» перевод: пока бокс отвечает — крутилка, второй раз '
      'не отправить; маршрут без стрелки', (tester) async {
    await setGlassSize(tester, glassWide);
    final api = _Api();
    final bloc = RecordingShiftBloc();
    addTearDown(bloc.close);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<LanguageProvider>.value(
            value: LanguageProvider.instance,
          ),
          BlocProvider<ShiftBloc>.value(value: bloc),
        ],
        child: glassApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.centerRight,
              child: CashDesksSheet(api: api),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Стрелки «→» нет в шрифте кассы: маршрут и «кто → кто» — через тире.
    expect(find.text('Ящик смены – Сейф'), findsOneWidget);
    expect(find.textContaining('Айна – Мерет'), findsOneWidget);
    expect(find.textContaining('→'), findsNothing);

    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.tap(find.text('Принять'));
    await tester.pump();
    expect(api.decided, [('t1', 'accept')]);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Занятая кнопка второго запроса не шлёт; «Отказать» тоже ждёт.
    await tester.tap(find.text('Принять'), warnIfMissed: false);
    await tester.tap(find.text('Отказать'), warnIfMissed: false);
    await tester.pump();
    expect(api.decided, hasLength(1));

    api.gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
