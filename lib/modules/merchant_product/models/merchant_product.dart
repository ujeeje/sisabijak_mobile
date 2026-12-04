/// Model produk milik merchant sesuai response dari `MerchantProductSerializer`.
class MerchantProduct {
  static const String statusAvailable = 'available';
  static const String statusSoldOut = 'sold_out';
  static const String statusInactive = 'inactive';

  final String productId;
  final String productName;
  final String merchantName;
  final String address;
  final int productStock;
  final String productStatus;
  final double realPrice;
  final double discountRate;
  final int discountPrice;
  final DateTime startPickup;
  final DateTime endPickup;
  final String photoUrl;
  final DateTime? createdAt;

  const MerchantProduct({
    required this.productId,
    required this.productName,
    required this.merchantName,
    required this.address,
    required this.productStock,
    required this.productStatus,
    required this.realPrice,
    required this.discountRate,
    required this.discountPrice,
    required this.startPickup,
    required this.endPickup,
    required this.photoUrl,
    this.createdAt,
  });

  String get statusLabel {
    switch (productStatus.toLowerCase()) {
      case statusAvailable:
        return 'Available';
      case statusSoldOut:
        return 'Sold Out';
      case statusInactive:
        return 'Inactive';
      default:
        return productStatus;
    }
  }

  bool get isAvailable => productStatus.toLowerCase() == statusAvailable;

  factory MerchantProduct.fromJson(Map<String, dynamic> json) {
    final realPrice = _parseDouble(json['real_price']);
    final discountRate = _parseDouble(json['discount_rate']);
    final rawDiscountPrice = json['discount_price'];
    final discountPrice = rawDiscountPrice is num
        ? rawDiscountPrice.round()
        : int.tryParse(rawDiscountPrice?.toString() ?? '') ??
              (realPrice * (1 - discountRate / 100)).round();

    return MerchantProduct(
      productId: (json['product_id'] ?? '').toString(),
      productName: (json['product_name'] ?? '').toString(),
      merchantName: (json['merchant_name'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      productStock: _parseInt(json['product_stock']),
      productStatus: (json['product_status'] ?? statusAvailable)
          .toString()
          .toLowerCase(),
      realPrice: realPrice,
      discountRate: discountRate,
      discountPrice: discountPrice,
      startPickup: _parseDateTime(json['start_pickup']) ?? DateTime.now(),
      endPickup:
          _parseDateTime(json['end_pickup']) ??
          DateTime.now().add(const Duration(hours: 3)),
      photoUrl: (json['photo_url'] ?? '').toString(),
      createdAt: _parseDateTime(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() => {
    'product_name': productName,
    'product_stock': productStock,
    'product_status': productStatus,
    'real_price': realPrice.toStringAsFixed(2),
    'discount_rate': discountRate.toStringAsFixed(2),
    'start_pickup': startPickup.toUtc().toIso8601String(),
    'end_pickup': endPickup.toUtc().toIso8601String(),
    if (address.isNotEmpty) 'address': address,
  };

  static double _parseDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  static int _parseInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    final parsed = DateTime.tryParse(value.toString());
    return parsed?.toLocal();
  }
}
