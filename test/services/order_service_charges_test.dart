import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tap_console/models/pos_order.dart';
import 'package:tap_console/services/auth_service.dart';
import 'package:tap_console/services/orders_api_service.dart';
import 'package:tap_console/utils/api_error_message.dart';

/// Птички услуг на заказе.
///
/// Раньше услугу добавляли по одной, а снимали крестиком на карточке — две
/// разные двери к одному и тому же, и каждая своим запросом. Теперь касса
/// отдаёт весь набор разом: коробка проверяет права на всё снятое до того,
/// как что-то запишет, и либо делает всё, либо не делает ничего.
class _FakeAuth extends AuthService {
  _FakeAuth(this.dio) : super.forTesting();

  final Dio dio;

  @override
  String? get accessToken => 'token';

  @override
  Dio get authenticatedDio => dio;
}

/// Записывает, что коробке отправили, и отвечает как коробка.
Dio _box({
  required List<String> seen,
  required List<Object?> bodies,
  int statusCode = 200,
  Object? body,
}) {
  final dio = Dio();
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        seen.add('${options.method} ${options.path}');
        bodies.add(options.data);
        final response = Response<dynamic>(
          requestOptions: options,
          statusCode: statusCode,
          data: body ?? <String, dynamic>{},
        );
        if (statusCode >= 400) {
          handler.reject(
            DioException(
              requestOptions: options,
              response: response,
              type: DioExceptionType.badResponse,
            ),
          );
          return;
        }
        handler.resolve(response);
      },
    ),
  );
  return dio;
}

/// Разбивка счёта, когда к еде прибавилась одна услуга.
///
/// Обслуживание было числом на заказе, и разбивка смотрела на это число.
/// Теперь оно строка в списке услуг — а число осталось нулём, и счёт, где
/// кроме обслуживания ничего нет, показывал итог больше еды, ничем эту
/// разницу не объясняя.
PosOrder _orderWithService({List<Map<String, dynamic>> services = const []}) =>
    PosOrder.fromJson({
      'id': 'o-54',
      'orderNumber': 54,
      'orderType': 'DINE_IN',
      'orderStatus': 'OPEN',
      'subtotal': '85.00',
      'total': '97.75',
      'items': <Map<String, dynamic>>[],
      'serviceCharges': services,
    });

void main() {
  test('переставленные птички уходят одним запросом', () async {
    final seen = <String>[];
    final bodies = <Object?>[];
    final api = OrdersApiService(
      authService: _FakeAuth(_box(seen: seen, bodies: bodies)),
    );

    await api.setServiceCharges(
      orderId: 'o-7',
      serviceChargeIds: ['vip', 'corkage'],
      note: 'Банкет по договору',
    );

    expect(seen, ['PUT /orders/o-7/service-charges']);
    expect(bodies.single, {
      'serviceChargeIds': ['vip', 'corkage'],
      'note': 'Банкет по договору',
    });
  });

  test('снятые все — это пустой список, а не отсутствие поля', () async {
    // Иначе коробка не отличит «снял всё» от «ничего не присылал».
    final seen = <String>[];
    final bodies = <Object?>[];
    final api = OrdersApiService(
      authService: _FakeAuth(_box(seen: seen, bodies: bodies)),
    );

    await api.setServiceCharges(orderId: 'o-7', serviceChargeIds: []);

    expect(bodies.single, {'serviceChargeIds': <String>[]});
  });

  test('отказ коробки доходит её словами', () async {
    final api = OrdersApiService(
      authService: _FakeAuth(
        _box(
          seen: <String>[],
          bodies: <Object?>[],
          statusCode: 403,
          body: {'message': 'Нет права снимать обслуживание'},
        ),
      ),
    );

    await expectLater(
      api.setServiceCharges(orderId: 'o-7', serviceChargeIds: []),
      throwsA(
        isA<Exception>().having(
          (e) => '$e',
          'сообщение',
          contains('Нет права снимать обслуживание'),
        ),
      ),
    );
  });

  test('отказ показывается словами коробки, без имени класса', () {
    // Кассир читает «Эту услугу снимает только тот, кому позволено», а не
    // «Exception: …»: имя класса ему ничего не говорит.
    expect(
      apiErrorMessage(
        Exception('Эту услугу снимает только тот, кому позволено'),
      ),
      'Эту услугу снимает только тот, кому позволено',
    );
  });

  test('заказ приносит, какая услуга за строкой и чем объяснили снятое', () {
    final order = PosOrder.fromJson({
      'id': 'o-7',
      'orderNumber': 7,
      'orderType': 'DINE_IN',
      'orderStatus': 'OPEN',
      'total': '195.50',
      'items': <Map<String, dynamic>>[],
      'serviceNote': 'Извинились перед гостем',
      'serviceCharges': [
        {
          'id': 'row-1',
          'serviceChargeId': 'svc-1',
          'nameSnapshot': 'Service',
          'nameRuSnapshot': 'Обслуживание',
          'direction': 'CHARGE',
          'chargeType': 'PERCENT',
          'amount': '15',
          'total': '25.50',
        },
      ],
    });

    expect(order.serviceCharges.single.serviceChargeId, 'svc-1');
    expect(order.serviceNote, 'Извинились перед гостем');
  });

  test('счёт с одной услугой показывает, из чего он сложился', () {
    final order = _orderWithService(
      services: [
        {
          'id': 'row-1',
          'serviceChargeId': 'svc-1',
          'nameSnapshot': 'Service',
          'nameRuSnapshot': 'Обслуживание',
          'direction': 'CHARGE',
          'chargeType': 'PERCENT',
          'amount': '15',
          'total': '12.75',
        },
      ],
    );

    expect(order.hasMoneyBreakdown, isTrue);
  });

  test('счёт без услуг и скидок разбивки не просит', () {
    expect(_orderWithService().hasMoneyBreakdown, isFalse);
  });
}
