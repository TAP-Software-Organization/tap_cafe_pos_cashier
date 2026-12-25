import 'package:dio/dio.dart';

import '../models/dish_composition.dart';
import '../models/dish_variant.dart';
import '../models/menu_category.dart';
import '../models/menu_combo.dart';
import '../models/menu_dish.dart';
import '../models/menu_extra.dart';
import 'auth_service.dart';

/// Authenticated menu management API (`/menu/*`).
/// A portion as the backend takes it. The two names the cafe left blank go
/// as null rather than echoing the base — an echoed string would look like a
/// translation somebody checked.
Map<String, dynamic> _variantJson(DishVariant v) => {
  'nameEn': v.nameEn,
  if (v.nameRu != null) 'nameRu': v.nameRu,
  if (v.nameTm != null) 'nameTm': v.nameTm,
  'priceDelta': v.priceDelta,
  'sortOrder': v.sortOrder,
};

class MenuControlApiService {
  MenuControlApiService({AuthService? authService})
    : _authService = authService ?? AuthService.instance;

  final AuthService _authService;

  Future<MenuCategory> createCategory({
    required String nameEn,
    String? nameRu,
    String? nameTm,
    int? sortOrder,
    String? parentCategoryId,
    String? imageId,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    final data = <String, dynamic>{'nameEn': nameEn};
    if (nameRu != null && nameRu.isNotEmpty) data['nameRu'] = nameRu;
    if (nameTm != null && nameTm.isNotEmpty) data['nameTm'] = nameTm;
    if (sortOrder != null) data['sortOrder'] = sortOrder;
    if (parentCategoryId != null) data['parentCategoryId'] = parentCategoryId;
    if (imageId != null) data['imageId'] = imageId;

    try {
      final response = await _authService.authenticatedDio.post(
        '/menu/categories',
        data: data,
      );

      final responseData = response.data;
      if (responseData is! Map<String, dynamic>) {
        throw Exception('Unexpected create category response format');
      }

      return MenuCategory.fromJson(responseData);
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to create category: $message');
    }
  }

  Future<MenuCategory> updateCategory({
    required String id,
    String? nameEn,
    String? nameRu,
    String? nameTm,
    int? sortOrder,
    bool? isActive,
    String? parentCategoryId,

    /// Take it out of its folder. A null `parentCategoryId` cannot say this —
    /// absent and «none» look the same on the wire — so clearing is its own
    /// flag, and the server reads the explicit null.
    bool clearParentCategory = false,
    String? imageId,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    final data = <String, dynamic>{};
    if (nameEn != null) data['nameEn'] = nameEn;
    if (nameRu != null) data['nameRu'] = nameRu;
    if (nameTm != null) data['nameTm'] = nameTm;
    if (sortOrder != null) data['sortOrder'] = sortOrder;
    if (isActive != null) data['isActive'] = isActive;
    if (parentCategoryId != null) data['parentCategoryId'] = parentCategoryId;
    if (clearParentCategory) data['parentCategoryId'] = null;
    if (imageId != null) data['imageId'] = imageId;

    try {
      final response = await _authService.authenticatedDio.patch(
        '/menu/categories/$id',
        data: data,
      );

      final responseData = response.data;
      if (responseData is Map<String, dynamic>) {
        return MenuCategory.fromJson(responseData);
      }

      final categories = await fetchCategories();
      return categories.firstWhere((category) => category.id == id);
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to update category: $message');
    }
  }

  /// Where a dish sits in its category, and nothing else.
  ///
  /// Deliberately not [updateDish], which takes the whole dish and replaces
  /// its portions, extras and categories as it goes — far too much to send
  /// because somebody dragged a row two places up.
  Future<void> setDishSortOrder({
    required String id,
    required int sortOrder,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      await _authService.authenticatedDio.patch(
        '/menu/dishes/$id',
        data: {'sortOrder': sortOrder},
      );
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to save the dish order: $message');
    }
  }

  /// Удаляет категорию или папку. `false` — бокс старше этой возможности:
  /// он только скрыл её, как делал всегда, и `deleted` в ответе не прислал.
  Future<bool> deleteCategory(String id, {required bool withContents}) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      final response = await _authService.authenticatedDio.delete(
        '/menu/categories/$id',
        queryParameters: {'withContents': '$withContents'},
      );
      final data = response.data;
      return data is Map && data['deleted'] == true;
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to delete category: $message');
    }
  }

  Future<({String id, String imageUrl})> uploadImage({
    required String folder,
    required String filePath,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      final formData = FormData.fromMap({
        'folder': folder,
        'file': await MultipartFile.fromFile(filePath),
      });

      final response = await _authService.authenticatedDio.post(
        '/menu/images',
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw Exception('Unexpected upload image response format');
      }

      final id = data['id'] as String?;
      final imageUrl = data['imageUrl'] as String?;
      if (id == null || imageUrl == null) {
        throw Exception('Upload response missing id or imageUrl');
      }

      return (id: id, imageUrl: imageUrl);
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to upload image: $message');
    }
  }

  Future<void> deleteDish(String id) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      await _authService.authenticatedDio.delete('/menu/dishes/$id');
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to delete dish: $message');
    }
  }

  Future<List<MenuDish>> addCategoryDishes({
    required String categoryId,
    required List<String> dishIds,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      final response = await _authService.authenticatedDio.post(
        '/menu/categories/$categoryId/dishes',
        data: {'dishIds': dishIds},
      );

      final data = response.data;
      if (data is List) {
        return data
            .map((item) => MenuDish.fromJson(item as Map<String, dynamic>))
            .toList();
      }

      return fetchDishes();
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to add dishes to category: $message');
    }
  }

  Future<MenuDish> setDishActive({
    required String id,
    required bool isActive,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      final response = await _authService.authenticatedDio.patch(
        '/menu/dishes/$id/active',
        data: {'isActive': isActive},
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        return MenuDish.fromJson(data);
      }

      final dishes = await fetchDishes();
      return dishes.firstWhere((dish) => dish.id == id);
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to set dish active: $message');
    }
  }

  Future<MenuCategory> setCategoryActive({
    required String id,
    required bool isActive,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      final response = await _authService.authenticatedDio.patch(
        '/menu/categories/$id/active',
        data: {'isActive': isActive},
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        return MenuCategory.fromJson(data);
      }

      final categories = await fetchCategories();
      return categories.firstWhere((category) => category.id == id);
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to set category active: $message');
    }
  }

  Future<MenuCombo> setComboActive({
    required String id,
    required bool isActive,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      final response = await _authService.authenticatedDio.patch(
        '/menu/combos/$id/active',
        data: {'isActive': isActive},
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        return MenuCombo.fromJson(data);
      }

      final combos = await fetchCombos();
      return combos.firstWhere((combo) => combo.id == id);
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to set combo active: $message');
    }
  }

  Future<List<MenuCategory>> fetchCategories() async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      final response = await _authService.authenticatedDio.get(
        '/menu/categories',
      );

      final data = response.data;
      if (data is! List) {
        throw Exception('Unexpected categories response format');
      }

      return data
          .map((item) => MenuCategory.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to fetch categories: $message');
    }
  }

  Future<List<MenuExtra>> fetchExtras() async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      final response = await _authService.authenticatedDio.get('/menu/extras');

      final data = response.data;
      if (data is! List) {
        throw Exception('Unexpected extras response format');
      }

      return data
          .map((item) => MenuExtra.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to fetch extras: $message');
    }
  }

  Future<MenuExtra> createExtra({
    required String nameEn,
    required String nameRu,
    required String nameTm,
    required double priceDelta,
    List<Map<String, Object?>> recipe = const [],
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      final response = await _authService.authenticatedDio.post(
        '/menu/extras',
        data: {
          'nameEn': nameEn,
          'nameRu': nameRu,
          'nameTm': nameTm,
          'priceDelta': priceDelta,
          if (recipe.isNotEmpty) 'recipe': recipe,
        },
      );

      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw Exception('Unexpected create extra response format');
      }

      return MenuExtra.fromJson(data);
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to create extra: $message');
    }
  }

  Future<MenuExtra> updateExtra({
    required String id,
    required String nameEn,
    required String nameRu,
    required String nameTm,
    required double priceDelta,
    required bool isActive,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      final response = await _authService.authenticatedDio.patch(
        '/menu/extras/$id',
        data: {
          'nameEn': nameEn,
          'nameRu': nameRu,
          'nameTm': nameTm,
          'priceDelta': priceDelta,
          'isActive': isActive,
        },
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        return MenuExtra.fromJson(data);
      }

      final extras = await fetchExtras();
      return extras.firstWhere((extra) => extra.id == id);
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to update extra: $message');
    }
  }

  Future<List<MenuDish>> fetchDishes() async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      final response = await _authService.authenticatedDio.get('/menu/dishes');

      final data = response.data;
      if (data is! List) {
        throw Exception('Unexpected dishes response format');
      }

      return data
          .map((item) => MenuDish.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to fetch dishes: $message');
    }
  }

  /// Состав блюда по техкарте — названия продуктов, без граммовки.
  ///
  /// `GET /menu/dishes/:dishId/composition?variantId=` — у порции своя
  /// техкарта, поэтому выбранная порция идёт в запрос. Старый бокс этого
  /// адреса не знает и отвечает 404: это не ошибка, а пустой состав.
  Future<List<DishCompositionItem>> fetchDishComposition(
    String dishId, {
    String? variantId,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      final response = await _authService.authenticatedDio.get(
        '/menu/dishes/$dishId/composition',
        queryParameters: {'variantId': ?variantId},
      );
      return DishCompositionItem.listFromResponse(response.data);
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return const [];
      rethrow;
    }
  }

  Future<MenuDish> createDish({
    required String nameEn,
    required String nameRu,
    required String nameTm,
    required double price,
    required List<String> categoryIds,
    String? descriptionEn,
    String? descriptionRu,
    String? descriptionTm,
    String? ingredientsEn,
    String? ingredientsRu,
    String? ingredientsTm,
    String? kitchenStationId,

    /// Whether `kitchenStationId` is being set at all — false leaves the
    /// dish's routing untouched, true writes it, null included.
    bool setKitchenStation = false,

    /// More stations the whole line prints at (card #176). Null leaves the
    /// key out: a box from before #176 refuses one it does not know.
    List<String>? extraStationIds,

    /// Whole minutes the kitchen needs. `setPrepMinutes` says whether the
    /// field was decided at all — false leaves it untouched, true writes it,
    /// null included, which is how a wrong estimate gets cleared.
    int? prepMinutes,
    bool setPrepMinutes = false,
    String? imageId,
    bool isNew = false,
    bool isComboOnly = false,
    List<String> extraIds = const [],

    /// The sizes this dish is sold in. Replace-all, like `extraIds`: whatever
    /// is sent is what the dish ends up with, and an empty list takes every
    /// portion away.
    List<DishVariant> variants = const [],

    /// What one of these takes off the shelf. The box refuses a new dish
    /// without it: a dish that sells and never deducts makes the shelf drift
    /// from the day it is added.
    List<Map<String, Object?>> recipe = const [],
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    final data = <String, dynamic>{
      'nameEn': nameEn,
      'nameRu': nameRu,
      'nameTm': nameTm,
      'price': price,
      'descriptionEn': descriptionEn ?? '',
      'descriptionRu': descriptionRu ?? '',
      'descriptionTm': descriptionTm ?? '',
      'ingredientsEn': ingredientsEn ?? '',
      'ingredientsRu': ingredientsRu ?? '',
      'ingredientsTm': ingredientsTm ?? '',
      'categoryIds': categoryIds,
      if (recipe.isNotEmpty) 'recipe': recipe,
      'isNew': isNew,
      'isComboOnly': isComboOnly,
      'extraIds': extraIds,
      'variants': [for (final v in variants) _variantJson(v)],
    };

    // Null is a value here, not an omission: it unroutes the dish. Only
    // `setKitchenStation` decides whether the field is sent at all.
    if (setKitchenStation) {
      data['kitchenStationId'] = kitchenStationId;
    }
    if (extraStationIds != null) {
      data['extraStationIds'] = extraStationIds;
    }
    // Same rule for the prep estimate: null clears it, which is what you want
    // when the number turned out to be wrong.
    if (setPrepMinutes) {
      data['prepMinutes'] = prepMinutes;
    }
    if (imageId != null) {
      data['imageId'] = imageId;
    }

    try {
      final response = await _authService.authenticatedDio.post(
        '/menu/dishes',
        data: data,
      );

      final responseData = response.data;
      if (responseData is! Map<String, dynamic>) {
        throw Exception('Unexpected create dish response format');
      }

      return MenuDish.fromJson(responseData);
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to create dish: $message');
    }
  }

  Future<MenuDish> updateDish({
    required String id,
    required String nameEn,
    required String nameRu,
    required String nameTm,
    required double price,
    required List<String> categoryIds,
    required bool isActive,
    String? descriptionEn,
    String? descriptionRu,
    String? descriptionTm,
    String? ingredientsEn,
    String? ingredientsRu,
    String? ingredientsTm,
    String? kitchenStationId,

    /// Whether `kitchenStationId` is being set at all — false leaves the
    /// dish's routing untouched, true writes it, null included.
    bool setKitchenStation = false,

    /// More stations the whole line prints at (card #176). Null leaves the
    /// key out: a box from before #176 refuses one it does not know.
    List<String>? extraStationIds,

    /// Whole minutes the kitchen needs. `setPrepMinutes` says whether the
    /// field was decided at all — false leaves it untouched, true writes it,
    /// null included, which is how a wrong estimate gets cleared.
    int? prepMinutes,
    bool setPrepMinutes = false,
    String? imageId,
    bool isNew = false,
    bool isComboOnly = false,
    List<String> extraIds = const [],

    /// The sizes this dish is sold in. Replace-all, like `extraIds`: whatever
    /// is sent is what the dish ends up with, and an empty list takes every
    /// portion away.
    List<DishVariant> variants = const [],
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    final data = <String, dynamic>{
      'nameEn': nameEn,
      'nameRu': nameRu,
      'nameTm': nameTm,
      'price': price,
      'descriptionEn': descriptionEn ?? '',
      'descriptionRu': descriptionRu ?? '',
      'descriptionTm': descriptionTm ?? '',
      'ingredientsEn': ingredientsEn ?? '',
      'ingredientsRu': ingredientsRu ?? '',
      'ingredientsTm': ingredientsTm ?? '',
      'categoryIds': categoryIds,
      'isNew': isNew,
      'isComboOnly': isComboOnly,
      'isActive': isActive,
      'extraIds': extraIds,
      'variants': [for (final v in variants) _variantJson(v)],
    };

    // Null is a value here, not an omission: it unroutes the dish. Only
    // `setKitchenStation` decides whether the field is sent at all.
    if (setKitchenStation) {
      data['kitchenStationId'] = kitchenStationId;
    }
    if (extraStationIds != null) {
      data['extraStationIds'] = extraStationIds;
    }
    // Same rule for the prep estimate: null clears it, which is what you want
    // when the number turned out to be wrong.
    if (setPrepMinutes) {
      data['prepMinutes'] = prepMinutes;
    }
    if (imageId != null) {
      data['imageId'] = imageId;
    }

    try {
      final response = await _authService.authenticatedDio.patch(
        '/menu/dishes/$id',
        data: data,
      );

      final responseData = response.data;
      if (responseData is Map<String, dynamic>) {
        return MenuDish.fromJson(responseData);
      }

      final dishes = await fetchDishes();
      return dishes.firstWhere((dish) => dish.id == id);
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to update dish: $message');
    }
  }

  Future<List<MenuCombo>> fetchCombos() async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      final response = await _authService.authenticatedDio.get('/menu/combos');

      final data = response.data;
      if (data is! List) {
        throw Exception('Unexpected combos response format');
      }

      return data
          .map((item) => MenuCombo.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to fetch combos: $message');
    }
  }

  Future<MenuCombo> createCombo({
    required String nameEn,
    required String nameRu,
    required String nameTm,
    required double basePrice,
    String? descriptionEn,
    String? descriptionRu,
    String? descriptionTm,
    String? imageId,
    List<String> categoryIds = const [],
    List<Map<String, dynamic>> slots = const [],
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    final data = <String, dynamic>{
      'nameEn': nameEn,
      'nameRu': nameRu,
      'nameTm': nameTm,
      'basePrice': basePrice,
      'descriptionEn': descriptionEn ?? '',
      'descriptionRu': descriptionRu ?? '',
      'descriptionTm': descriptionTm ?? '',
      'categoryIds': categoryIds,
      'slots': slots,
    };

    if (imageId != null) {
      data['imageId'] = imageId;
    }

    try {
      final response = await _authService.authenticatedDio.post(
        '/menu/combos',
        data: data,
      );

      final responseData = response.data;
      if (responseData is! Map<String, dynamic>) {
        throw Exception('Unexpected create combo response format');
      }

      return MenuCombo.fromJson(responseData);
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to create combo: $message');
    }
  }

  Future<MenuCombo> updateCombo({
    required String id,
    required String nameEn,
    required String nameRu,
    required String nameTm,
    required double basePrice,
    required bool isActive,
    String? descriptionEn,
    String? descriptionRu,
    String? descriptionTm,
    String? imageId,
    List<String> categoryIds = const [],
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    final data = <String, dynamic>{
      'nameEn': nameEn,
      'nameRu': nameRu,
      'nameTm': nameTm,
      'basePrice': basePrice,
      'descriptionEn': descriptionEn ?? '',
      'descriptionRu': descriptionRu ?? '',
      'descriptionTm': descriptionTm ?? '',
      'categoryIds': categoryIds,
      'isActive': isActive,
    };

    if (imageId != null) {
      data['imageId'] = imageId;
    }

    try {
      final response = await _authService.authenticatedDio.patch(
        '/menu/combos/$id',
        data: data,
      );

      final responseData = response.data;
      if (responseData is Map<String, dynamic>) {
        return MenuCombo.fromJson(responseData);
      }

      final combos = await fetchCombos();
      return combos.firstWhere((combo) => combo.id == id);
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to update combo: $message');
    }
  }

  Future<void> createComboSlot({
    required String comboId,
    required Map<String, dynamic> slot,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      await _authService.authenticatedDio.post(
        '/menu/combos/$comboId/slots',
        data: slot,
      );
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to create combo slot: $message');
    }
  }

  Future<void> updateComboSlot({
    required String comboId,
    required String slotId,
    required Map<String, dynamic> slot,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      await _authService.authenticatedDio.patch(
        '/menu/combos/$comboId/slots/$slotId',
        data: slot,
      );
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to update combo slot: $message');
    }
  }

  Future<void> deleteComboSlot({
    required String comboId,
    required String slotId,
  }) async {
    if (_authService.accessToken == null) {
      throw StateError('Not authenticated');
    }

    try {
      await _authService.authenticatedDio.delete(
        '/menu/combos/$comboId/slots/$slotId',
      );
    } on DioException catch (error) {
      final message = error.response?.data is Map
          ? ((error.response?.data as Map)['message'] ?? error.message)
          : error.message;
      throw Exception('Failed to delete combo slot: $message');
    }
  }
}
