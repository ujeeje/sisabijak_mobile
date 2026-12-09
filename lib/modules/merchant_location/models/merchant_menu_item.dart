import '../../catalog/models/product.dart';
import '../utils/location_utils.dart';

/// Jenis menu yang ditampilkan di halaman Merchant Location sesuai desain:
/// - [surplusDiscount]: Bagian "Diskon 12.12" (Surplus hari ini)
/// - [regular]: Bagian "Menu Reguler Merchant" (Harga normal)
enum MerchantMenuType { surplusDiscount, regular }

/// Model item menu yang terhubung dengan [MerchantLocation] dan dapat
/// langsung dikonversi menjadi [Product] untuk ditambahkan ke [CartDraft].
class MerchantMenuItem {
  final String id;
  final String merchantId;
  final String merchantName;
  final String merchantAddress;
  final String name;
  final String description;
  final String imageUrl;
  final int price;
  final int originalPrice;
  final double discountPercent;
  final double rating;
  final int reviewCount;
  final int prepMinutes;
  final int stock;
  final double distanceMeters;
  final DateTime startPickup;
  final DateTime endPickup;
  final MerchantMenuType menuType;
  final double carbonSavedKg;

  const MerchantMenuItem({
    required this.id,
    required this.merchantId,
    required this.merchantName,
    required this.merchantAddress,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.price,
    required this.originalPrice,
    required this.discountPercent,
    required this.rating,
    required this.reviewCount,
    required this.prepMinutes,
    required this.stock,
    required this.distanceMeters,
    required this.startPickup,
    required this.endPickup,
    required this.menuType,
    this.carbonSavedKg = 0.8,
  });

  bool get isSurplusDiscount =>
      menuType == MerchantMenuType.surplusDiscount && discountPercent > 0;

  String get formattedPrice => LocationUtils.formatRupiah(price);

  String get formattedOriginalPrice =>
      LocationUtils.formatRupiah(originalPrice);

  String get formattedDistance => LocationUtils.formatDistance(distanceMeters);

  String get formattedPickupWindow =>
      LocationUtils.formatPickupWindow(startPickup, endPickup);

  MerchantMenuItem copyWith({
    String? merchantId,
    double? distanceMeters,
    int? stock,
  }) {
    return MerchantMenuItem(
      id: id,
      merchantId: merchantId ?? this.merchantId,
      merchantName: merchantName,
      merchantAddress: merchantAddress,
      name: name,
      description: description,
      imageUrl: imageUrl,
      price: price,
      originalPrice: originalPrice,
      discountPercent: discountPercent,
      rating: rating,
      reviewCount: reviewCount,
      prepMinutes: prepMinutes,
      stock: stock ?? this.stock,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      startPickup: startPickup,
      endPickup: endPickup,
      menuType: menuType,
      carbonSavedKg: carbonSavedKg,
    );
  }

  /// Konversi ke model [Product] lintas modul agar tombol "Tambahkan Menu"
  /// langsung terintegrasi dengan [CartDraft] dan [CartCheckoutPage].
  Product toCatalogProduct() {
    return Product(
      productId: id,
      productName: name,
      merchantName: merchantName,
      address: merchantAddress,
      productStock: stock,
      realPrice: originalPrice.toDouble(),
      discountRate: discountPercent,
      discountPrice: price,
      startPickup: startPickup,
      endPickup: endPickup,
      photoUrl: imageUrl,
      avgRating: rating,
      reviewCount: reviewCount,
      canReview: false,
    );
  }

  /// Membuat [MerchantMenuItem] dari respons API `/api/v1/catalog/products/`
  /// dengan menautkan koordinat/jarak merchant yang cocok.
  factory MerchantMenuItem.fromCatalogProduct(
    Product product, {
    required String merchantId,
    required double distanceMeters,
    String? fallbackDescription,
  }) {
    final bool hasDiscount =
        product.discountRate > 0 && product.discountPrice < product.realPrice;

    return MerchantMenuItem(
      id: product.productId,
      merchantId: merchantId,
      merchantName: product.merchantName,
      merchantAddress: product.address,
      name: product.productName,
      description:
          fallbackDescription ??
          'Fresh surplus selection from ${product.merchantName}, ready for pickup '
              'between ${LocationUtils.formatPickupWindow(product.startPickup, product.endPickup)}. '
              'Reserve this daily deal to save great food and reduce waste.',
      imageUrl: product.photoUrl,
      price: product.discountPrice,
      originalPrice: product.realPrice.round(),
      discountPercent: product.discountRate,
      rating: product.avgRating > 0 ? product.avgRating : 4.8,
      reviewCount: product.reviewCount,
      prepMinutes: 10,
      stock: product.productStock,
      distanceMeters: distanceMeters,
      startPickup: product.startPickup,
      endPickup: product.endPickup,
      menuType: hasDiscount
          ? MerchantMenuType.surplusDiscount
          : MerchantMenuType.regular,
    );
  }

  factory MerchantMenuItem.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();

    double parseDouble(dynamic value, double fallback) {
      if (value == null) return fallback;
      if (value is num) return value.toDouble();
      return double.tryParse(value.toString()) ?? fallback;
    }

    int parseInt(dynamic value, int fallback) {
      if (value == null) return fallback;
      if (value is num) return value.round();
      return double.tryParse(value.toString())?.round() ?? fallback;
    }

    final discount = parseDouble(
      json['discount_percentage'] ?? json['discount_rate'],
      0,
    );
    final original = parseInt(json['original_price'] ?? json['real_price'], 0);
    final discounted = parseInt(
      json['discounted_price'] ?? json['discount_price'] ?? json['price'],
      original,
    );

    return MerchantMenuItem(
      id: (json['product_id'] ?? json['id'] ?? '').toString(),
      merchantId: (json['id_merchant'] ?? json['merchant_id'] ?? '').toString(),
      merchantName: (json['merchant_name'] ?? 'Mitra SisaBijak').toString(),
      merchantAddress: (json['address'] ?? '').toString(),
      name: (json['product_name'] ?? json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString().isNotEmpty
          ? json['description'].toString()
          : 'Daily surplus deal from ${json['merchant_name'] ?? 'SisaBijak Partner'}.',
      imageUrl: (json['photo_url'] ?? json['image_url'] ?? '').toString(),
      price: discounted,
      originalPrice: original > 0 ? original : discounted,
      discountPercent: discount,
      rating: parseDouble(json['avg_rating'] ?? json['rating'], 4.8),
      reviewCount: parseInt(json['review_count'], 12),
      prepMinutes: parseInt(json['prep_minutes'], 10),
      stock: parseInt(json['product_stock'] ?? json['stock'], 5),
      distanceMeters: parseDouble(json['distance_meters'], 500),
      startPickup: json['start_pickup'] != null
          ? DateTime.parse(json['start_pickup'].toString()).toLocal()
          : now,
      endPickup: json['end_pickup'] != null
          ? DateTime.parse(json['end_pickup'].toString()).toLocal()
          : now.add(const Duration(hours: 4)),
      menuType: discount > 0
          ? MerchantMenuType.surplusDiscount
          : MerchantMenuType.regular,
      carbonSavedKg: parseDouble(json['carbon_saved_kg'], 0.8),
    );
  }
}
