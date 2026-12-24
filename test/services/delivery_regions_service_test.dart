import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/models/delivery_region.dart';
import 'package:tap_console/services/auth_service.dart';
import 'package:tap_console/services/delivery_regions_service.dart';

class _FakeAuth extends AuthService {
  _FakeAuth(this.dio) : super.forTesting();

  final Dio dio;

  @override
  Dio get authenticatedDio => dio;
}

/// Список районов бывает пустым по двум разным причинам, и касса ведёт себя
/// по-разному: старый бокс районов не знает, а пропавшая на минуту связь —
/// не повод прятать выбор посреди заказа.
void main() {
  const region = DeliveryRegion(id: 3, name: 'Ак Базар', fee: 20);

  test('непонятная строка выпадает, сбой связи список не стирает', () async {
    Object? body = {
      'regions': [
        {'id': 3, 'name': 'Ак Базар', 'fee': 20},
        {'id': 4, 'name': 'Без цены', 'fee': null},
      ],
    };
    int? refuse;
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            expect(options.path, '/orders/delivery-regions');
            if (body != null) {
              return handler.resolve(
                Response(requestOptions: options, statusCode: 200, data: body),
              );
            }
            handler.reject(
              DioException(
                requestOptions: options,
                response: refuse == null
                    ? null
                    : Response(requestOptions: options, statusCode: refuse),
              ),
            );
          },
        ),
      );
    final service = DeliveryRegionsService(authService: _FakeAuth(dio));

    expect(await service.load(), [region]);
    expect(service.byId(3), region);
    expect(service.byId(null), isNull);

    body = null;
    expect(await service.load(), [region]);
    refuse = 400;
    expect(await service.load(), isEmpty);
  });
}
