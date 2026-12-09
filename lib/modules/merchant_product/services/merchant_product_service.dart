import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../common/constants/api_endpoints.dart';
import '../../authentication/services/auth_service.dart';
import '../models/merchant_product.dart';

/// Service CRUD untuk mengelola produk milik merchant melalui DRF API.
class MerchantProductService {
  static final MerchantProductService instance = MerchantProductService();
  static const Duration _timeout = Duration(seconds: 15);

  final AuthService _authService;
  final http.Client _client;

  MerchantProductService({AuthService? authService, http.Client? client})
    : _authService = authService ?? AuthService.instance,
      _client = client ?? http.Client();

  /// Mengambil daftar produk merchant dengan filter opsional [query] dan [status].
  Future<List<MerchantProduct>> fetchProducts({
    String? query,
    String? status,
    String? merchantUsername,
  }) async {
    final queryParams = <String, String>{};
    final trimmedQuery = query?.trim() ?? '';
    if (trimmedQuery.isNotEmpty) {
      queryParams['q'] = trimmedQuery;
    }

    final trimmedStatus = status?.trim() ?? '';
    if (trimmedStatus.isNotEmpty && trimmedStatus.toLowerCase() != 'all') {
      queryParams['status'] = trimmedStatus.toLowerCase();
    }

    final effectiveUsername =
        merchantUsername?.trim() ?? _authService.currentUser?.username.trim();
    if (effectiveUsername != null && effectiveUsername.isNotEmpty) {
      queryParams['merchant_username'] = effectiveUsername;
    }

    final uri = Uri.parse(ApiEndpoints.merchantProductsList)
        .replace(queryParameters: queryParams.isEmpty ? null : queryParams);

    final response = await _authService.get(uri.toString());
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        response.statusCode,
        _extractErrorMessage(
          response.body,
          fallback: 'Could not load the product list.',
        ),
      );
    }

    final decoded = _decodeJson(response.body);
    if (decoded is! List) {
      throw const ApiException(500, 'Invalid product list format.');
    }

    return decoded
        .whereType<Map<String, dynamic>>()
        .map(MerchantProduct.fromJson)
        .toList();
  }

  /// Mengambil detail satu produk merchant berdasarkan [productId].
  Future<MerchantProduct> fetchProductDetail(String productId) async {
    final response = await _authService.get(
      ApiEndpoints.merchantProductDetail(productId),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        response.statusCode,
        _extractErrorMessage(
          response.body,
          fallback: 'Could not load product details.',
        ),
      );
    }

    final decoded = _decodeJson(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const ApiException(500, 'Invalid product detail format.');
    }

    return MerchantProduct.fromJson(decoded);
  }

  /// Membuat produk surplus baru untuk merchant.
  Future<MerchantProduct> createProduct({
    required String productName,
    required int productStock,
    required String productStatus,
    required double realPrice,
    required double discountRate,
    required DateTime startPickup,
    required DateTime endPickup,
    String address = '',
    List<int>? photoBytes,
    String? photoFilename,
  }) {
    return _submitProduct(
      url: ApiEndpoints.merchantProductCreate,
      productName: productName,
      productStock: productStock,
      productStatus: productStatus,
      realPrice: realPrice,
      discountRate: discountRate,
      startPickup: startPickup,
      endPickup: endPickup,
      address: address,
      photoBytes: photoBytes,
      photoFilename: photoFilename,
      fallbackError: 'Could not add the product.',
    );
  }

  /// Memperbarui data produk merchant berdasarkan [productId].
  Future<MerchantProduct> updateProduct({
    required String productId,
    required String productName,
    required int productStock,
    required String productStatus,
    required double realPrice,
    required double discountRate,
    required DateTime startPickup,
    required DateTime endPickup,
    String address = '',
    List<int>? photoBytes,
    String? photoFilename,
  }) {
    return _submitProduct(
      url: ApiEndpoints.merchantProductUpdate(productId),
      productName: productName,
      productStock: productStock,
      productStatus: productStatus,
      realPrice: realPrice,
      discountRate: discountRate,
      startPickup: startPickup,
      endPickup: endPickup,
      address: address,
      photoBytes: photoBytes,
      photoFilename: photoFilename,
      fallbackError: 'Could not update the product.',
    );
  }

  /// Menghapus produk (atau menonaktifkannya jika sudah memiliki pesanan).
  Future<String> deleteProduct(String productId) async {
    final response = await _authService.post(
      ApiEndpoints.merchantProductDelete(productId),
    );
    final bodyMap = _decodeMap(response.body);
    final isSuccess =
        response.statusCode >= 200 &&
        response.statusCode < 300 &&
        (bodyMap['status'] != false);

    if (!isSuccess) {
      throw ApiException(
        response.statusCode,
        _extractErrorMessage(
          response.body,
          fallback: 'Could not delete the product.',
        ),
      );
    }

    final message = bodyMap['message']?.toString().trim();
    return (message != null && message.isNotEmpty)
        ? message
        : 'Product deleted successfully.';
  }

  Future<MerchantProduct> _submitProduct({
    required String url,
    required String productName,
    required int productStock,
    required String productStatus,
    required double realPrice,
    required double discountRate,
    required DateTime startPickup,
    required DateTime endPickup,
    required String address,
    required List<int>? photoBytes,
    required String? photoFilename,
    required String fallbackError,
  }) async {
    final payload = <String, dynamic>{
      'product_name': productName.trim(),
      'product_stock': productStock,
      'product_status': productStatus.toLowerCase(),
      'real_price': realPrice.toStringAsFixed(2),
      'discount_rate': discountRate.toStringAsFixed(2),
      'start_pickup': startPickup.toUtc().toIso8601String(),
      'end_pickup': endPickup.toUtc().toIso8601String(),
      if (address.trim().isNotEmpty) 'address': address.trim(),
    };

    late final http.Response response;
    if (photoBytes != null && photoBytes.isNotEmpty) {
      final request = http.MultipartRequest('POST', Uri.parse(url));
      final headers = Map<String, String>.from(_authService.authHeaders)
        ..remove('Content-Type');
      request.headers.addAll(headers);
      payload.forEach((key, value) {
        request.fields[key] = value.toString();
      });
      request.files.add(
        http.MultipartFile.fromBytes(
          'product_photo',
          photoBytes,
          filename: (photoFilename != null && photoFilename.trim().isNotEmpty)
              ? photoFilename.trim()
              : 'product.jpg',
        ),
      );

      final streamed = await _client.send(request).timeout(_timeout);
      response = await http.Response.fromStream(streamed);
      if (response.statusCode == 401) {
        _authService.clearSession();
        throw const ApiException(
          401,
          'Your session has ended. Please sign in again.',
        );
      }
    } else {
      response = await _authService.post(url, body: payload);
    }

    final bodyMap = _decodeMap(response.body);
    final isSuccess =
        response.statusCode >= 200 &&
        response.statusCode < 300 &&
        (bodyMap['status'] != false);

    if (!isSuccess) {
      throw ApiException(
        response.statusCode,
        _extractErrorMessage(response.body, fallback: fallbackError),
      );
    }

    final productJson = bodyMap['data'];
    if (productJson is Map<String, dynamic>) {
      return MerchantProduct.fromJson(productJson);
    }
    if (bodyMap.containsKey('product_id')) {
      return MerchantProduct.fromJson(bodyMap);
    }

    throw const ApiException(
      500,
      'Product data was not found in the response.',
    );
  }

  dynamic _decodeJson(String body) {
    if (body.trim().isEmpty) return null;
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> _decodeMap(String body) {
    final decoded = _decodeJson(body);
    return decoded is Map<String, dynamic> ? decoded : {};
  }

  String _extractErrorMessage(String body, {required String fallback}) {
    final map = _decodeMap(body);
    final message = map['message'] ?? map['detail'] ?? map['error'];
    if (message != null && message.toString().trim().isNotEmpty) {
      return message.toString().trim();
    }
    return fallback;
  }
}
