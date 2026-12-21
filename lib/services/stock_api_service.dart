import 'package:dio/dio.dart';

import '../models/dish_food_cost.dart';
import '../models/producible.dart';
import '../models/receiving.dart';
import 'data_changes.dart';
import '../models/stock_catalog.dart';
import '../models/stock_movement.dart';
import 'auth_service.dart';

/// The till's window on the stock ledger (`/stock`).
class StockApiService {
  StockApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  /// What the kitchen can make, with its recipe and what is on hand.
  ///
  /// Every name comes back in all three languages; which one is shown is the
  /// screen's business, and it changes the moment the cafe switches language.
  Future<List<Producible>> producibles() async {
    try {
      final response = await _authService.authenticatedDio.get(
        '/stock/producibles',
      );
      final data = response.data;
      if (data is! List)
        throw Exception('Unexpected producibles response format');
      return data
          .map((e) => Producible.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      throw Exception('Failed to load producibles: ${_message(error)}');
    }
  }

  /// Record a batch. The ingredients leave and the batch arrives together.
  Future<void> produce({
    required String productId,
    required int batches,
    required double outputQty,
    String? note,
  }) async {
    try {
      await _authService.authenticatedDio.post(
        '/stock/production',
        data: {
          'productId': productId,
          'batches': batches,
          'outputQty': outputQty,
          if (note != null && note.isNotEmpty) 'note': note,
        },
      );
      DataChanges.instance.changed(DataTopic.stock);
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  /// What the branch holds, what it is worth, and what is running low.
  /// Бокс постарше фильтров истории не знает (Расул, 18 дек 2026).
  ///
  /// Nest у нас отвечает на незнакомый параметр `400 property … should not
  /// exist`. Ломать из-за этого экран, который раньше работал, нельзя:
  /// список бокс отдаёт прекрасно, просто целиком. Поэтому запрос
  /// повторяется без фильтров, а экран по этому флагу говорит, что
  /// фильтры заработают после обновления бокса.
  bool filtersUnsupported = false;

  static bool _refusedFilters(DioException error) {
    if (error.response?.statusCode != 400) return false;
    return '${error.response?.data}'.contains('should not exist');
  }

  Future<List<StockBalance>> balances() async {
    try {
      final response = await _authService.authenticatedDio.get(
        '/stock/balances',
      );
      final data = response.data;
      if (data is! List) throw Exception('Unexpected balances response format');
      return data
          .map((e) => StockBalance.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      throw Exception('Failed to load balances: ${_message(error)}');
    }
  }

  /// What happened to the stock: every movement, newest first.
  ///
  /// With a [productId] this is one ingredient's life and the reply carries
  /// the period's totals; without it, everything that moved, and no totals —
  /// grams and millilitres do not add up.
  Future<StockHistory> movements({
    String? productId,
    String? storagePlaceId,
    String? reason,
    String? wasteReason,
    DateTime? from,
    DateTime? to,
    int? take,
    int? skip,
  }) async {
    try {
      final response = await _authService.authenticatedDio.get(
        '/stock/movements',
        queryParameters: <String, dynamic>{
          if (productId != null) 'productId': productId,
          if (storagePlaceId != null) 'storagePlaceId': storagePlaceId,
          if (reason != null) 'reason': reason,
          if (wasteReason != null) 'wasteReason': wasteReason,
          // The box reads the period by when a movement happened, so both
          // ends go over in UTC and come back in the till's own zone.
          if (from != null) 'from': from.toUtc().toIso8601String(),
          if (to != null) 'to': to.toUtc().toIso8601String(),
          if (take != null) 'take': take,
          if (skip != null) 'skip': skip,
        },
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw Exception('Unexpected movements response format');
      }
      return StockHistory.fromJson(data);
    } on DioException catch (error) {
      if (_refusedFilters(error) && wasteReason != null) {
        filtersUnsupported = true;
        return movements(
          productId: productId,
          storagePlaceId: storagePlaceId,
          reason: 'WASTE',
          from: from,
          to: to,
          take: take,
          skip: skip,
        );
      }
      throw Exception('Failed to load movements: ${_message(error)}');
    }
  }

  /// Something is gone and nobody sold it.
  Future<void> writeOff({
    required String productId,
    required double quantity,
    required String reason,
    String? storagePlaceId,
    String? note,
  }) async {
    try {
      await _authService.authenticatedDio.post(
        '/stock/write-off',
        data: {
          'productId': productId,
          'quantity': quantity,
          'reason': reason,
          if (storagePlaceId != null) 'storagePlaceId': storagePlaceId,
          if (note != null && note.isNotEmpty) 'note': note,
        },
      );
      DataChanges.instance.changed(DataTopic.stock);
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  /// Stock moves from one place in the branch to another.
  Future<void> transfer({
    required String productId,
    required double quantity,
    required String fromPlaceId,
    required String toPlaceId,
  }) async {
    try {
      await _authService.authenticatedDio.post(
        '/stock/transfer',
        data: {
          'productId': productId,
          'quantity': quantity,
          'fromPlaceId': fromPlaceId,
          'toPlaceId': toPlaceId,
        },
      );
      DataChanges.instance.changed(DataTopic.stock);
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  /// What a receiving line can name: products, their purchase units, suppliers.
  Future<ReceivingOptions> receivingOptions() async {
    try {
      final response = await _authService.authenticatedDio.get(
        '/stock/receiving-options',
      );
      return ReceivingOptions.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Failed to load receiving options: ${_message(error)}');
    }
  }

  /// Goods came in: the invoice and the stock move together, or neither does.
  Future<void> receive({
    String? supplierId,
    String? number,
    required List<Map<String, dynamic>> lines,
  }) async {
    try {
      await _authService.authenticatedDio.post(
        '/stock/receive',
        data: {
          if (supplierId != null) 'supplierId': supplierId,
          if (number != null && number.isNotEmpty) 'number': number,
          'lines': lines,
        },
      );
      DataChanges.instance.changed(DataTopic.stock);
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  // ----- stocktaking (card #115) -----

  /// Приходы этого филиала, свежие сверху — последние пятьдесят.
  Future<List<SupplyInvoiceSummary>> invoices({
    String? supplierId,
    String? storagePlaceId,
    DateTime? from,
    DateTime? to,
    int? take,
    int? skip,
  }) async {
    try {
      final response = await _authService.authenticatedDio.get(
        '/stock/invoices',
        queryParameters: <String, dynamic>{
          if (supplierId != null) 'supplierId': supplierId,
          if (storagePlaceId != null) 'storagePlaceId': storagePlaceId,
          // Период уходит в UTC, как у движений: коробка читает накладную по
          // её собственной дате, а касса показывает её в своём часе.
          if (from != null) 'from': from.toUtc().toIso8601String(),
          if (to != null) 'to': to.toUtc().toIso8601String(),
          if (take != null) 'take': take,
          if (skip != null) 'skip': skip,
        },
      );
      final data = response.data;
      if (data is! List) throw Exception('Unexpected invoices response format');
      return data
          .map((e) => SupplyInvoiceSummary.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      // Бокс постарше фильтров не знает: спрашиваем у него список целиком.
      final filtered =
          supplierId != null ||
          storagePlaceId != null ||
          from != null ||
          to != null ||
          take != null ||
          skip != null;
      if (_refusedFilters(error) && filtered) {
        filtersUnsupported = true;
        return invoices();
      }
      throw Exception('Failed to load the deliveries: ${_message(error)}');
    }
  }

  /// Одна накладная со строками: что привезли, сколько и почём.
  Future<SupplyInvoiceFull> invoice(String id) async {
    try {
      final response = await _authService.authenticatedDio.get(
        '/stock/invoices/$id',
      );
      return SupplyInvoiceFull.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Failed to load the delivery: ${_message(error)}');
    }
  }

  /// Пересчёты этого филиала, свежие сверху — последние пятьдесят.
  ///
  /// Узкий кладовщик видит пересчёты только своих мест: отбор делает бокс.
  Future<List<StockCountSummary>> counts({
    String? storagePlaceId,
    DateTime? from,
    DateTime? to,
    int? take,
    int? skip,
  }) async {
    try {
      final response = await _authService.authenticatedDio.get(
        '/stock/counts',
        queryParameters: <String, dynamic>{
          if (storagePlaceId != null) 'storagePlaceId': storagePlaceId,
          if (from != null) 'from': from.toUtc().toIso8601String(),
          if (to != null) 'to': to.toUtc().toIso8601String(),
          if (take != null) 'take': take,
          if (skip != null) 'skip': skip,
        },
      );
      final data = response.data;
      if (data is! List) throw Exception('Unexpected counts response format');
      return data
          .map((e) => StockCountSummary.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      final filtered =
          storagePlaceId != null ||
          from != null ||
          to != null ||
          take != null ||
          skip != null;
      if (_refusedFilters(error) && filtered) {
        filtersUnsupported = true;
        return counts();
      }
      throw Exception('Failed to load the counts: ${_message(error)}');
    }
  }

  /// Один пересчёт целиком: строки с ожидаемым, посчитанным и причиной.
  Future<StockCount> count(String id) async {
    try {
      final response = await _authService.authenticatedDio.get(
        '/stock/counts/$id',
      );
      return StockCount.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Failed to load the count: ${_message(error)}');
    }
  }

  /// Open a count sheet: every product, and what the books say right now.
  Future<StockCount> startCount({String? storagePlaceId}) async {
    try {
      final response = await _authService.authenticatedDio.post(
        '/stock/counts',
        data: {if (storagePlaceId != null) 'storagePlaceId': storagePlaceId},
      );
      return StockCount.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Failed to start the count: ${_message(error)}');
    }
  }

  /// Save the sheet as it stands — the whole sheet, every time, so a till
  /// that was offline needs to know nothing about what the box already has.
  Future<StockCount> saveCount(
    String id,
    List<Map<String, dynamic>> lines,
  ) async {
    try {
      final response = await _authService.authenticatedDio.patch(
        '/stock/counts/$id',
        data: {'lines': lines},
      );
      return StockCount.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Failed to save the count: ${_message(error)}');
    }
  }

  /// Post it: one movement per difference, each with its reason.
  Future<StockCount> postCount(String id) async {
    try {
      final response = await _authService.authenticatedDio.post(
        '/stock/counts/$id/post',
      );
      DataChanges.instance.changed(DataTopic.stock);
      return StockCount.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Failed to post the count: ${_message(error)}');
    }
  }

  // ----- the catalogue (card #134) -----

  /// Every ingredient and batch the branch has named, with what it costs and
  /// what is on hand. Retired ones only when asked for.
  Future<List<CatalogProduct>> catalogProducts({
    bool includeInactive = false,
  }) async {
    try {
      final response = await _authService.authenticatedDio.get(
        '/stock/products',
        queryParameters: includeInactive ? {'includeInactive': 'true'} : null,
      );
      final data = response.data;
      if (data is! List) throw Exception('Unexpected products response format');
      return data
          .map((e) => CatalogProduct.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      throw Exception('Failed to load the catalogue: ${_message(error)}');
    }
  }

  /// Фудкост каждого блюда — для списка блюд в «Управлении меню» (Расул,
  /// 17 дек 2026). Считает бокс, здесь только разбор ответа.
  ///
  /// Старый бокс этого адреса не знает, и тогда список просто молчит о
  /// себестоимости: показывать её — не то, ради чего стоит ронять экран.
  Future<List<DishFoodCost>> dishCosts() async {
    try {
      final response = await _authService.authenticatedDio.get(
        '/stock/dish-costs',
      );
      final data = response.data;
      if (data is! List) return const [];
      return data
          .whereType<Map>()
          .map((e) => DishFoodCost.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } on DioException {
      return const [];
    }
  }

  /// Где эта позиция стоит: блюда, добавки, комбо и заготовки поимённо.
  ///
  /// Счёт приходит вместе со справочником, а имена — только когда их
  /// спросили: список на одну позицию никому не нужен, пока её не открыли.
  Future<List<ProductUse>> productUsage(String id) async {
    try {
      final response = await _authService.authenticatedDio.get(
        '/stock/products/$id/usage',
      );
      final data = response.data;
      final uses = data is Map<String, dynamic> ? data['uses'] : null;
      if (uses is! List) return const [];
      return uses
          .map((e) => ProductUse.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      throw Exception('Failed to load where it is used: ${_message(error)}');
    }
  }

  /// Name a new ingredient or batch.
  Future<CatalogProduct> createProduct(Map<String, dynamic> body) async {
    try {
      final response = await _authService.authenticatedDio.post(
        '/stock/products',
        data: body,
      );
      DataChanges.instance.changed(DataTopic.products);
      return CatalogProduct.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  Future<CatalogProduct> updateProduct(
    String id,
    Map<String, dynamic> body,
  ) async {
    try {
      final response = await _authService.authenticatedDio.patch(
        '/stock/products/$id',
        data: body,
      );
      DataChanges.instance.allChanged(const [
        DataTopic.products,
        DataTopic.stock,
      ]);
      return CatalogProduct.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  /// Убрать позицию совсем (Расул, 17 дек 2026: «чтобы этого ингредиента
  /// вообще не было видно»).
  ///
  /// Бокс пускает только то, что нигде не числится, и отказом говорит, где
  /// позиция стоит, — это сообщение и показываем.
  Future<void> deleteProductForever(String id) async {
    try {
      await _authService.authenticatedDio.delete('/stock/products/$id/forever');
      DataChanges.instance.changed(DataTopic.products);
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  /// Retire it. Never deleted: every movement ever written points at it, and
  /// a deleted product would take its own history with it.
  Future<void> retireProduct(String id) async {
    try {
      await _authService.authenticatedDio.delete('/stock/products/$id');
      DataChanges.instance.changed(DataTopic.products);
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  /// What one of something takes out of the store room.
  Future<CatalogRecipe> recipe(String ownerKind, String ownerId) async {
    try {
      final response = await _authService.authenticatedDio.get(
        '/stock/recipes/$ownerKind/$ownerId',
      );
      return CatalogRecipe.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception('Failed to load the tech card: ${_message(error)}');
    }
  }

  /// The whole card at once — the server replaces what was there, because
  /// half a saved recipe would deduct half a dish at the next sale.
  Future<CatalogRecipe> setRecipe({
    required String ownerKind,
    required String ownerId,
    required List<Map<String, dynamic>> lines,
  }) async {
    try {
      final response = await _authService.authenticatedDio.post(
        '/stock/recipes',
        data: {'ownerKind': ownerKind, 'ownerId': ownerId, 'lines': lines},
      );
      DataChanges.instance.changed(DataTopic.recipes);
      return CatalogRecipe.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  /// The groups the catalogue is sorted into, in the cafe's own order.
  ///
  /// Switched-off ones come down too when asked for: a group taken out of use
  /// still has to be findable to be put back, and its products are sitting
  /// under «the rest» meanwhile.
  Future<List<CatalogCategory>> catalogCategories({
    bool includeInactive = false,
  }) async {
    try {
      final response = await _authService.authenticatedDio.get(
        '/stock/categories',
        queryParameters: includeInactive ? {'includeInactive': 'true'} : null,
      );
      final data = response.data;
      if (data is! List) {
        throw Exception('Unexpected categories response format');
      }
      return data
          .map((e) => CatalogCategory.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      throw Exception('Failed to load the groups: ${_message(error)}');
    }
  }

  Future<CatalogCategory> saveCategory(
    String? id,
    Map<String, dynamic> body,
  ) async {
    try {
      final dio = _authService.authenticatedDio;
      final response = id == null
          ? await dio.post('/stock/categories', data: body)
          : await dio.patch('/stock/categories/$id', data: body);
      DataChanges.instance.changed(DataTopic.categories);
      return CatalogCategory.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  /// Whose name goes on a delivery note.
  Future<List<CatalogSupplier>> catalogSuppliers() async {
    try {
      final response = await _authService.authenticatedDio.get(
        '/stock/suppliers',
      );
      final data = response.data;
      if (data is! List)
        throw Exception('Unexpected suppliers response format');
      return data
          .map((e) => CatalogSupplier.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      throw Exception('Failed to load suppliers: ${_message(error)}');
    }
  }

  Future<CatalogSupplier> saveSupplier(
    String? id,
    Map<String, dynamic> body,
  ) async {
    try {
      final dio = _authService.authenticatedDio;
      final response = id == null
          ? await dio.post('/stock/suppliers', data: body)
          : await dio.patch('/stock/suppliers/$id', data: body);
      DataChanges.instance.changed(DataTopic.suppliers);
      return CatalogSupplier.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  /// The store room, the kitchen, the bar.
  Future<List<CatalogPlace>> catalogPlaces() async {
    try {
      final response = await _authService.authenticatedDio.get('/stock/places');
      final data = response.data;
      if (data is! List) throw Exception('Unexpected places response format');
      return data
          .map((e) => CatalogPlace.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      throw Exception('Failed to load storage places: ${_message(error)}');
    }
  }

  Future<CatalogPlace> savePlace(String? id, Map<String, dynamic> body) async {
    try {
      final dio = _authService.authenticatedDio;
      final response = id == null
          ? await dio.post('/stock/places', data: body)
          : await dio.patch('/stock/places/$id', data: body);
      DataChanges.instance.changed(DataTopic.places);
      return CatalogPlace.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw Exception(_message(error));
    }
  }

  String _message(DioException error) {
    final data = error.response?.data;
    if (data is Map && data['message'] != null) return '${data['message']}';
    return error.message ?? 'Network error';
  }
}
