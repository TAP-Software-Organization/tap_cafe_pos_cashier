import 'dart:io';

import 'package:baytown_admin/models/cart_order.dart';
import 'package:baytown_admin/models/category.dart';
import 'package:baytown_admin/models/modificator.dart';
import 'package:baytown_admin/models/order_status.dart';
import 'package:baytown_admin/models/paginated_orders.dart';
import 'package:baytown_admin/providers/language_provider.dart';
import 'package:dio/dio.dart';
import '../models/order.dart';
import '../models/order_stats.dart';
import '../models/printer.dart';
import '../models/product.dart';
import '../providers/selected_printer_provider.dart';

class ApiService {
  // static const String baseUrl = 'http://192.168.100.200:3000';
  static const String baseUrl = 'http://localhost:3000';

  late final Dio _dio;

  ApiService({String? customBaseUrl}) {
    _dio = Dio(
      BaseOptions(
        baseUrl: customBaseUrl ?? baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    // Add interceptors for logging and error handling
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          print('🌐 Request: ${options.method} ${options.path}');
          if (options.data != null) {
            print('📤 Data: ${options.data}');
          }
          return handler.next(options);
        },
        onResponse: (response, handler) {
          print(
            '✅ Response: ${response.statusCode} ${response.requestOptions.path}',
          );
          return handler.next(response);
        },
        onError: (error, handler) {
          print('❌ Error: ${error.message}');
          if (error.response != null) {
            print('❌ Response data: ${error.response?.data}');
          }
          return handler.next(error);
        },
      ),
    );
  }

  /// Query params for lang (tm, ru, en).
  Map<String, String> get _langParams => {
    'lang': LanguageProvider.instance.lang,
  };

  // ==================== Orders API ====================

  /// Fetch orders with pagination and optional filters.
  Future<PaginatedOrders> fetchOrders({
    int page = 1,
    int limit = 20,
    String? status,
    String? search,
    DateTime? dateFrom,
    DateTime? dateTo,
  }) async {
    final params = <String, dynamic>{
      ..._langParams,
      'page': page,
      'limit': limit,
    };
    if (status != null) params['status'] = status;
    if (search != null && search.isNotEmpty) {
      final id = int.tryParse(search);
      if (id != null) {
        params['orderNumber'] = id;
      }
    }
    if (dateFrom != null) {
      params['dateFrom'] =
          '${dateFrom.year.toString().padLeft(4, '0')}-${dateFrom.month.toString().padLeft(2, '0')}-${dateFrom.day.toString().padLeft(2, '0')}';
    }
    if (dateTo != null) {
      params['dateTo'] =
          '${dateTo.year.toString().padLeft(4, '0')}-${dateTo.month.toString().padLeft(2, '0')}-${dateTo.day.toString().padLeft(2, '0')}';
    }

    final response = await _dio.get('/orders', queryParameters: params);

    if (response.statusCode == 200) {
      return PaginatedOrders.fromJson(response.data as Map<String, dynamic>);
    } else {
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        type: DioExceptionType.badResponse,
        error: 'Failed to fetch orders',
      );
    }
  }

  /// Fetch order statistics (net sales, counts by status, most sold products).
  /// [dateFrom] and [dateTo] optionally filter stats to the selected date range.
  Future<OrderStats> getOrderStats({
    DateTime? dateFrom,
    DateTime? dateTo,
  }) async {
    final queryParams = <String, dynamic>{};
    if (dateFrom != null) {
      queryParams['dateFrom'] =
          '${dateFrom.year.toString().padLeft(4, '0')}-${dateFrom.month.toString().padLeft(2, '0')}-${dateFrom.day.toString().padLeft(2, '0')}';
    }
    if (dateTo != null) {
      queryParams['dateTo'] =
          '${dateTo.year.toString().padLeft(4, '0')}-${dateTo.month.toString().padLeft(2, '0')}-${dateTo.day.toString().padLeft(2, '0')}';
    }
    final response = await _dio.get(
      '/orders/stats',
      queryParameters: queryParams.isNotEmpty ? queryParams : null,
    );
    if (response.statusCode == 200) {
      return OrderStats.fromJson(response.data as Map<String, dynamic>);
    } else {
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        type: DioExceptionType.badResponse,
        error: 'Failed to fetch order stats',
      );
    }
  }

  /// Fetch a single order by ID
  Future<Order> fetchOrderById(int id) async {
    try {
      final response = await _dio.get(
        '/orders/$id',
        queryParameters: _langParams,
      );

      if (response.statusCode == 200) {
        return Order.fromJson(response.data as Map<String, dynamic>);
      } else {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
          error: 'Failed to fetch order',
        );
      }
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Update order (items: quantity, modificatorIds). Only PENDING/ACCEPTED.
  Future<Order> patchOrder(int id, Map<String, dynamic> body) async {
    try {
      final response = await _dio.patch(
        '/orders/$id',
        data: body,
        queryParameters: _langParams,
      );
      if (response.statusCode != 200) {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
          error: 'Failed to update order',
        );
      }
      return Order.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Update order status (accept/cancel)
  /// For accept: sends current selected printerId in body { "printerId": id }.
  Future<Order> updateStatus(int id, OrderStatus status) async {
    try {
      final statusString = status == OrderStatus.accepted ? 'accept' : 'cancel';
      final Map<String, dynamic>? data;
      if (status == OrderStatus.accepted) {
        final printerId = await _getStoredPrinterId();
        data = printerId != null ? {'printerId': printerId} : null;
      } else {
        data = null;
      }
      final response = await _dio.patch(
        '/orders/$id/$statusString',
        data: data,
      );

      if (response.statusCode == 200) {
        return Order.fromJson(response.data as Map<String, dynamic>);
      } else {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
          error: 'Failed to update order status',
        );
      }
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Create a new order manually. Includes selected printer ID from local storage if set.
  Future<bool> createOrder(CartOrder order) async {
    try {
      final orderData = Map<String, dynamic>.from(order.toJson());
      final printerId = await _getStoredPrinterId();
      if (printerId != null) {
        orderData['printerId'] = printerId;
      }
      print('📤 Creating order with data: $orderData');

      final response = await _dio.post('/orders', data: orderData);

      if (response.statusCode == 201 || response.statusCode == 200) {
        print('✅ Order created successfully');
        return true;
      } else {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
          error: 'Failed to create order',
        );
      }
    } on DioException catch (e) {
      // Log the full error details
      if (e.response != null) {
        print('❌ Order creation error: ${e.response?.statusCode}');
        print('❌ Full error response: ${e.response?.data}');
        print('❌ Error headers: ${e.response?.headers}');

        // Try to extract detailed error message
        final errorData = e.response?.data;
        String? detailedMessage;
        if (errorData is Map) {
          detailedMessage =
              errorData['message'] ??
              errorData['error'] ??
              errorData['detail'] ??
              errorData.toString();
        } else if (errorData is String) {
          detailedMessage = errorData;
        }

        if (detailedMessage != null) {
          print('❌ Backend error message: $detailedMessage');
        }
      } else {
        print('❌ No response received: ${e.message}');
      }
      throw _handleError(e);
    } catch (e) {
      print('❌ Unexpected error creating order: $e');
      print('❌ Error type: ${e.runtimeType}');
      rethrow;
    }
  }

  /// Delete an order
  Future<void> deleteOrder(int id) async {
    try {
      final response = await _dio.delete('/orders/$id');

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
          error: 'Failed to delete order',
        );
      }
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Reprint order check to selected printers.
  /// [orderId] – order id (path), [printerIds] – list of printer ids (request body).
  Future<void> reprintOrder(int orderId, List<int> printerIds) async {
    try {
      final response = await _dio.post(
        '/orders/$orderId/reprint',
        data: {'printerIds': printerIds},
      );
      if (response.statusCode != 200 &&
          response.statusCode != 201 &&
          response.statusCode != 204) {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
          error: 'Reprint request failed',
        );
      }
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ==================== Modificators API ====================

  /// List all modificators
  Future<List<Modificator>> getModificators() async {
    try {
      final response = await _dio.get('/modificators');
      if (response.statusCode != 200) throw _badResponse(response);
      final List<dynamic> data = response.data as List<dynamic>;
      return data
          .map((e) => Modificator.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Get one modificator
  Future<Modificator> getModificator(int id) async {
    try {
      final response = await _dio.get('/modificators/$id');
      if (response.statusCode != 200) throw _badResponse(response);
      return Modificator.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Create modificator. Body: nameTm, nameRu, nameEn, price.
  Future<Modificator> createModificator(Map<String, dynamic> body) async {
    try {
      final response = await _dio.post('/modificators', data: body);
      if (response.statusCode != 201 && response.statusCode != 200) {
        throw _badResponse(response);
      }
      return Modificator.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Update modificator
  Future<Modificator> updateModificator(
    int id,
    Map<String, dynamic> body,
  ) async {
    try {
      final response = await _dio.patch('/modificators/$id', data: body);
      if (response.statusCode != 200) throw _badResponse(response);
      return Modificator.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Delete modificator
  Future<void> deleteModificator(int id) async {
    try {
      final response = await _dio.delete('/modificators/$id');
      if (response.statusCode != 200 && response.statusCode != 204) {
        throw _badResponse(response);
      }
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ==================== Printers API ====================

  /// Get all printers
  Future<List<Printer>> getPrinters() async {
    try {
      final response = await _dio.get('/printers');
      if (response.statusCode != 200) throw _badResponse(response);
      final List<dynamic> data = response.data as List<dynamic>;
      return data
          .map((e) => Printer.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Get printer by ID
  Future<Printer> getPrinter(int id) async {
    try {
      final response = await _dio.get('/printers/$id');
      if (response.statusCode != 200) throw _badResponse(response);
      return Printer.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Create printer. Body: name, ip, isKitchen.
  Future<Printer> createPrinter(Map<String, dynamic> body) async {
    try {
      final response = await _dio.post('/printers', data: body);
      if (response.statusCode != 201 && response.statusCode != 200) {
        throw _badResponse(response);
      }
      return Printer.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Update printer (PATCH)
  Future<Printer> updatePrinter(int id, Map<String, dynamic> body) async {
    try {
      final response = await _dio.patch('/printers/$id', data: body);
      if (response.statusCode != 200) throw _badResponse(response);
      return Printer.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Delete printer
  Future<void> deletePrinter(int id) async {
    try {
      final response = await _dio.delete('/printers/$id');
      if (response.statusCode != 200 && response.statusCode != 204) {
        throw _badResponse(response);
      }
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<int?> _getStoredPrinterId() async {
    return SelectedPrinterProvider.getSelectedPrinterId();
  }

  DioException _badResponse(Response response) {
    return DioException(
      requestOptions: response.requestOptions,
      response: response,
      type: DioExceptionType.badResponse,
      error: 'Request failed',
    );
  }

  // ==================== Products API ====================

  /// Fetch all categories (with products)
  Future<List<Category>> getCategories() async {
    try {
      final response = await _dio.get(
        '/categories',
        queryParameters: _langParams,
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = response.data as List<dynamic>;
        return data
            .map((json) => Category.fromJson(json as Map<String, dynamic>))
            .toList();
      } else {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
          error: 'Failed to fetch categories',
        );
      }
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Create a category. DTO: { nameTm?, nameRu?, nameEn?, description?, imageUrl?, isAvailable? }
  Future<void> createCategory(Map<String, dynamic> dto) async {
    try {
      final response = await _dio.post('/categories', data: dto);
      if (response.statusCode != 201 && response.statusCode != 200) {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
          error: 'Failed to create category',
        );
      }
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Update a category. DTO: { nameTm?, nameRu?, nameEn?, description?, imageUrl?, isAvailable? }
  Future<void> updateCategory(int id, Map<String, dynamic> dto) async {
    try {
      final response = await _dio.patch('/categories/$id', data: dto);
      if (response.statusCode != 200) {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
          error: 'Failed to update category',
        );
      }
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Delete a category
  Future<void> deleteCategory(int id) async {
    try {
      final response = await _dio.delete('/categories/$id');
      if (response.statusCode != 200 && response.statusCode != 204) {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
          error: 'Failed to delete category',
        );
      }
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Reorder categories. Body: { categoryIds: [2,1,3] }. Returns categories in new order.
  Future<List<Category>> reorderCategories(List<int> categoryIds) async {
    try {
      final response = await _dio.patch(
        '/categories/reorder',
        data: <String, dynamic>{'categoryIds': categoryIds},
      );
      if (response.statusCode != 200) {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
          error: 'Failed to reorder categories',
        );
      }
      final List<dynamic> data = response.data as List<dynamic>;
      return data
          .map((json) => Category.fromJson(json as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Fetch products by category (optional filter)
  Future<List<Product>> getProductsByCategory(String category) async {
    try {
      final params = {..._langParams, 'category': category};
      final response = await _dio.get('/products', queryParameters: params);

      if (response.statusCode == 200) {
        final List<dynamic> data = response.data as List<dynamic>;
        return data
            .map((json) => Product.fromJson(json as Map<String, dynamic>))
            .toList();
      } else {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
          error: 'Failed to fetch products by category',
        );
      }
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Reorder products. Body: { productIds: [3,1,2,5,4] }. Returns all products in new order.
  Future<List<Product>> reorderProducts(List<int> productIds) async {
    try {
      final response = await _dio.patch(
        '/products/reorder',
        data: <String, dynamic>{'productIds': productIds},
      );
      if (response.statusCode != 200) {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
          error: 'Failed to reorder products',
        );
      }
      final List<dynamic> data = response.data as List<dynamic>;
      return data
          .map((json) => Product.fromJson(json as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Fetch a single product by ID
  Future<Product> getProductById(int id) async {
    try {
      final response = await _dio.get(
        '/products/$id',
        queryParameters: _langParams,
      );

      if (response.statusCode == 200) {
        return Product.fromJson(response.data as Map<String, dynamic>);
      } else {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
          error: 'Failed to fetch product',
        );
      }
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Create a new product. Optional modificatorIds list.
  Future<bool> createProduct({
    required double price,
    required int categoryId,
    String? nameTm,
    String? nameRu,
    String? nameEn,
    String? imageUrl,
    int? imageId,
    bool? isAvailable,
    List<int>? modificatorIds,
  }) async {
    try {
      final data = <String, dynamic>{'price': price, 'categoryId': categoryId};
      if (nameTm != null && nameTm.isNotEmpty) data['nameTm'] = nameTm;
      if (nameRu != null && nameRu.isNotEmpty) data['nameRu'] = nameRu;
      if (nameEn != null && nameEn.isNotEmpty) data['nameEn'] = nameEn;
      if (imageUrl != null) data['imageUrl'] = imageUrl;
      if (imageId != null) data['imageId'] = imageId;
      if (isAvailable != null) data['isAvailable'] = isAvailable;
      if (modificatorIds != null) data['modificatorIds'] = modificatorIds;

      final response = await _dio.post('/products', data: data);

      if (response.statusCode == 201 || response.statusCode == 200) {
        return true;
      }
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        type: DioExceptionType.badResponse,
        error: 'Failed to create product',
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Upload a product image. POST /images/upload, multipart/form-data field "file".
  /// Accepted: jpeg, png, gif, webp, max 5MB. Returns 201 with { id, url }.
  Future<({int id, String url})> uploadProductImage(File file) async {
    try {
      const maxBytes = 5 * 1024 * 1024; // 5MB
      if (await file.length() > maxBytes) {
        throw Exception('Image must be 5MB or smaller');
      }

      final fileName = file.path.split(RegExp(r'[/\\]')).last;
      final ext = fileName.split('.').last.toLowerCase();
      const allowedExtensions = ['jpg', 'jpeg', 'png', 'gif', 'webp'];
      if (!allowedExtensions.contains(ext)) {
        throw Exception('Invalid file type. Use jpeg, png, gif or webp.');
      }

      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          file.path,
          filename: fileName.isEmpty ? 'image.jpg' : fileName,
        ),
      });

      final response = await _dio.post<Map<String, dynamic>>(
        '/images/upload',
        data: formData,
        options: Options(
          sendTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
        ),
      );

      if (response.statusCode != 201) {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
          error: response.data is Map
              ? (response.data as Map)['message'] ?? 'Upload failed'
              : 'Upload failed',
        );
      }

      final data = response.data;
      if (data == null) throw Exception('Upload response was empty');

      final id = data['id'];
      final url = data['url'] as String?;
      if (url == null || url.isEmpty) {
        throw Exception('Upload response did not contain url');
      }
      final idNum = id is int
          ? id
          : (id is num ? id.toInt() : int.tryParse(id?.toString() ?? ''));
      if (idNum == null) {
        throw Exception('Upload response did not contain id');
      }
      return (id: idNum, url: url);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Update a product (PATCH). UpdateProductDto: nameTm?, nameRu?, nameEn?, price?, categoryId?, imageId?, imageUrl?, isAvailable?
  Future<Product> updateProduct(int id, Map<String, dynamic> dto) async {
    try {
      final response = await _dio.patch('/products/$id', data: dto);

      if (response.statusCode == 200) {
        return Product.fromJson(response.data as Map<String, dynamic>);
      }
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        type: DioExceptionType.badResponse,
        error: 'Failed to update product',
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Update product availability
  Future<Product> updateProductAvailability(int id, bool available) async {
    try {
      final response = await _dio.patch(
        '/products/$id',
        data: <String, dynamic>{'isAvailable': available},
      );

      if (response.statusCode == 200) {
        return Product.fromJson(response.data as Map<String, dynamic>);
      }
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        type: DioExceptionType.badResponse,
        error: 'Failed to update product availability',
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Delete a product
  Future<void> deleteProduct(int id) async {
    try {
      final response = await _dio.delete('/products/$id');

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
          error: 'Failed to delete product',
        );
      }
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ==================== Error Handling ====================

  Exception _handleError(DioException error) {
    String message = 'An error occurred';

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
        message = 'Connection timeout. Please check your internet connection.';
        break;
      case DioExceptionType.sendTimeout:
        message = 'Send timeout. Please try again.';
        break;
      case DioExceptionType.receiveTimeout:
        message = 'Receive timeout. Please try again.';
        break;
      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        if (statusCode != null) {
          switch (statusCode) {
            case 400:
              message = 'Bad request. ${_extractErrorMessage(error)}';
              break;
            case 401:
              message = 'Unauthorized. Please login again.';
              break;
            case 403:
              message = 'Forbidden. You don\'t have permission.';
              break;
            case 404:
              message = 'Resource not found.';
              break;
            case 500:
              final errorMsg = _extractErrorMessage(error);
              message = errorMsg.isNotEmpty
                  ? 'Server error: $errorMsg'
                  : 'Server error. Please check backend logs for details.';
              break;
            default:
              message = 'Error ${statusCode}: ${_extractErrorMessage(error)}';
          }
        }
        break;
      case DioExceptionType.cancel:
        message = 'Request cancelled.';
        break;
      case DioExceptionType.connectionError:
        message = 'Connection failed. Please check your network connection.';
        break;
      case DioExceptionType.badCertificate:
        message = 'Bad certificate. Connection is not secure.';
        break;
      case DioExceptionType.unknown:
        message = 'Unknown error occurred. ${error.message ?? ""}';
        break;
    }

    return ApiException(message, error.response?.statusCode);
  }

  String _extractErrorMessage(DioException error) {
    try {
      final data = error.response?.data;
      if (data is Map<String, dynamic>) {
        // Try multiple common error message fields
        return data['message'] ??
            data['error'] ??
            data['detail'] ??
            data['statusCode']?.toString() ??
            '';
      } else if (data is String) {
        return data;
      } else if (data != null) {
        return data.toString();
      }
      return '';
    } catch (e) {
      print('Error extracting error message: $e');
      return '';
    }
  }
}

/// Custom exception for API errors
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}
