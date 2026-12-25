import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tap_console/blocs/shift/shift_bloc.dart';
import 'package:tap_console/blocs/shift/shift_event.dart';
import 'package:tap_console/blocs/shift/shift_state.dart';
import 'package:tap_console/models/shift.dart';
import 'package:tap_console/providers/language_provider.dart';
import 'package:tap_console/services/shifts_api_service.dart';
import 'package:tap_console/widgets/ds/ds.dart';
import 'package:tap_console/widgets/shift_dialogs.dart';

import 'pay_glass_support.dart';

// Диалоги смены на подставных данных — для теста и для снимка.

/// Смена, которая ничего не шлёт, а запоминает, о чём её попросили.
class RecordingShiftBloc extends ShiftBloc {
  RecordingShiftBloc({this.saving = false});

  final bool saving;
  final List<ShiftEvent> events = [];

  @override
  ShiftState get state => ShiftState(isSaving: saving);

  @override
  void add(ShiftEvent event) => events.add(event);
}

/// Бокс, который отвечает готовой сменой.
class FixedShiftApi extends ShiftsApiService {
  FixedShiftApi(this.shift);

  final Shift? shift;

  @override
  Future<Shift?> fetchCurrentShift() async => shift;
}

/// Бокс, который отвечает не сразу: сверка приходит, когда уже набирают.
class SlowShiftApi extends ShiftsApiService {
  final Completer<Shift?> answer = Completer<Shift?>();

  @override
  Future<Shift?> fetchCurrentShift() => answer.future;
}

Shift shiftWithDrawer({bool card = true}) => Shift.fromJson({
  'id': 's1',
  'branchId': 'b1',
  'openedBy': 'u1',
  'openedAt': '2026-12-25T09:02:00.000',
  'openingCash': '1380.00',
  'status': 'OPEN',
  'expectedCash': '5380.00',
  if (card) 'expectedCard': '4730.00',
  'drawer': {
    'openingCash': '1380.00',
    'cashPayments': '7200.00',
    'cashRefunds': '0.00',
    'debtRepaidCash': '150.00',
    'cashIn': '0.00',
    'expenses': '320.00',
    'salaryAdvances': '1030.00',
    'cashOut': '2000.00',
    'expectedCash': '5380.00',
    if (card) 'cardPayments': '4730.00',
  },
});

/// Смена от бокса, который сверку не считает.
Shift shiftOfOldBox() => Shift.fromJson({
  'id': 's1',
  'branchId': 'b1',
  'openedBy': 'u1',
  'openedAt': '2026-12-25T09:02:00.000',
  'openingCash': '0',
  'status': 'OPEN',
});

/// Экран с двумя кнопками, открывающими диалоги смены.
Future<RecordingShiftBloc> pumpShiftDialogs(
  WidgetTester tester,
  Size size, {
  Shift? shift,
  ShiftsApiService? api,
  bool saving = false,
  bool softShadows = false,
}) async {
  await setGlassSize(tester, size, softShadows: softShadows);
  final bloc = RecordingShiftBloc(saving: saving);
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
        home: GlassBackground(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: Builder(
              builder: (context) => Column(
                children: [
                  TextButton(
                    onPressed: () => showOpenShiftDialog(context),
                    child: const Text('open'),
                  ),
                  TextButton(
                    onPressed: () => showCloseShiftDialog(
                      context,
                      api: api ?? FixedShiftApi(shift),
                    ),
                    child: const Text('close'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  return bloc;
}
