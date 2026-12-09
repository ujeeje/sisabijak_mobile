import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../common/constants/api_endpoints.dart';
import '../../authentication/services/auth_service.dart';
import '../models/cart_draft.dart';

class OrderService {
  static final OrderService instance = OrderService();
  final AuthService _auth = AuthService.instance;

  Map<String, dynamic> _decode(String body) {
    if (body.trim().isEmpty) return {};
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : {};
    } catch (_) {
      return {};
    }
  }

  Future<Map<String, dynamic>> checkout(List<CartItem> items) async {
    final response = await _auth.post(
      ApiEndpoints.orderCheckout,
      body: {
        'items': items
            .map(
              (item) => {
                'product_id': item.product.productId,
                'quantity': item.quantity,
              },
            )
            .toList(),
      },
    );
    final data = _decode(response.body);
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        data['status'] == true) {
      return data;
    }
    throw ApiException(
      response.statusCode,
      (data['message'] ?? 'Checkout failed.').toString(),
    );
  }

  Future<Map<String, dynamic>> fetchPayment(int orderId) async {
    final response = await _auth.get(ApiEndpoints.orderPayment(orderId));
    final data = _decode(response.body);
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        data['status'] == true) {
      return data;
    }
    throw ApiException(
      response.statusCode,
      (data['message'] ?? 'Could not load payment details.').toString(),
    );
  }

  Future<String> fetchPaymentStatus(int orderId) async {
    final response = await _auth.get(ApiEndpoints.orderPaymentStatus(orderId));
    final data = _decode(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return (data['status'] ?? 'pending').toString();
    }
    throw ApiException(
      response.statusCode,
      (data['message'] ?? 'Could not check the payment status.').toString(),
    );
  }

  Future<Map<String, dynamic>> scanSimulatorPayment(
    List<int> bytes,
    String filename,
  ) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse(ApiEndpoints.orderSimulatorBayar),
    );
    final headers = Map<String, String>.from(_auth.authHeaders)
      ..remove('Content-Type');
    request.headers.addAll(headers);
    request.fields['action'] = 'scan';
    request.files.add(
      http.MultipartFile.fromBytes(
        'payment_proof',
        bytes,
        filename: filename.isNotEmpty ? filename : 'payment_proof.png',
      ),
    );
    final streamed = await request.send().timeout(const Duration(seconds: 15));
    final response = await http.Response.fromStream(streamed);
    final data = _decode(response.body);
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        data['status'] == true) {
      return data;
    }
    throw ApiException(
      response.statusCode,
      (data['message'] ?? 'Could not scan SisaBayarQR.').toString(),
    );
  }

  Future<Map<String, dynamic>> scanSimulatorPaymentToken(String qrData) async {
    var token = qrData.trim();
    const prefix = 'SISABIJAK-PAY:';
    if (token.startsWith(prefix)) {
      token = token.substring(prefix.length).trim();
    }
    final response = await _auth.post(
      ApiEndpoints.orderSimulatorBayar,
      body: {'action': 'scan', 'payment_token': token},
    );
    final data = _decode(response.body);
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        data['status'] == true) {
      return data;
    }
    throw ApiException(
      response.statusCode,
      (data['message'] ?? 'Could not verify SisaBayarQR.').toString(),
    );
  }

  Future<Map<String, dynamic>> confirmSimulatorPayment(String token) async {
    final response = await _auth.post(
      ApiEndpoints.orderSimulatorBayar,
      body: {'action': 'confirm', 'payment_token': token.trim()},
    );
    final data = _decode(response.body);
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        data['status'] == true) {
      return data;
    }
    throw ApiException(
      response.statusCode,
      (data['message'] ?? 'Payment confirmation failed.').toString(),
    );
  }

  Future<Map<String, dynamic>> fetchMerchantOrders() async {
    final response = await _auth.get(ApiEndpoints.orderMerchant);
    final data = _decode(response.body);
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        data['status'] == true) {
      return data;
    }
    throw ApiException(
      response.statusCode,
      (data['message'] ?? 'Could not load merchant orders.').toString(),
    );
  }

  Future<Map<String, dynamic>> checkClaimCode(String code) async {
    final uri = Uri.parse(ApiEndpoints.orderMerchantValidate)
        .replace(queryParameters: {'code': code.trim().toUpperCase()});
    final response = await _auth.get(uri.toString());
    final data = _decode(response.body);
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        data['status'] == true) {
      return data;
    }
    throw ApiException(
      response.statusCode,
      (data['message'] ?? 'Claim code not found.').toString(),
    );
  }

  Future<Map<String, dynamic>> uploadClaimQrImage(
    List<int> bytes,
    String filename,
  ) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse(ApiEndpoints.orderMerchantValidate),
    );
    final headers = Map<String, String>.from(_auth.authHeaders)
      ..remove('Content-Type');
    request.headers.addAll(headers);
    request.fields['action'] = 'check';
    request.files.add(
      http.MultipartFile.fromBytes(
        'claim_qr_image',
        bytes,
        filename: filename.isNotEmpty ? filename : 'claim_qr.png',
      ),
    );
    final streamed = await request.send().timeout(const Duration(seconds: 15));
    final response = await http.Response.fromStream(streamed);
    final data = _decode(response.body);
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        data['status'] == true) {
      return data;
    }
    throw ApiException(
      response.statusCode,
      (data['message'] ?? 'Could not read Claim QR image.').toString(),
    );
  }

  Future<Map<String, dynamic>> confirmClaimCode(String code) async {
    final response = await _auth.post(
      ApiEndpoints.orderMerchantValidate,
      body: {'action': 'confirm', 'claim_qr_code': code.trim().toUpperCase()},
    );
    final data = _decode(response.body);
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        data['status'] == true) {
      return data;
    }
    throw ApiException(
      response.statusCode,
      (data['message'] ?? 'Could not confirm the claim.').toString(),
    );
  }

  Future<Map<String, dynamic>> withdraw() async {
    final response = await _auth.post(ApiEndpoints.orderMerchantWithdraw);
    final data = _decode(response.body);
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        data['status'] == true) {
      return data;
    }
    throw ApiException(
      response.statusCode,
      (data['message'] ?? 'Could not withdraw the balance.').toString(),
    );
  }
}
