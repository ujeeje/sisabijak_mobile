import '../../catalog/models/product.dart';
import 'cart_draft.dart';

/// Explicit opt-in to the example data used in the approved Figma design.
/// It never creates server orders, processes money, or changes the real cart.
abstract final class OrderPreview {
  static const enabled = bool.fromEnvironment('ORDER_DESIGN_PREVIEW');
  static const consumerId = 'SB-261020-004';
  static const merchantId = 'SB-261020-003';
  static const paymentReference = 'SBPAY-486FFCD6FCF8';
  static const buyerName = 'Ayu Lestari';
  static const consumerDeadline = '20 Oct 2026, 17:13';
  static const merchantDeadline = '20 Oct 2026, 16:22';
  static const paymentQrAsset = 'assets/order/payment-preview.png';
  static const claimQrAsset = 'assets/order/claim-preview.png';

  static Product product() => Product(
    productId: 'DESIGN-PREVIEW',
    productName: 'Mystery Bread Box',
    merchantName: 'Roti Kita Bakery',
    address: 'Jl. Melati No. 12, Bandung',
    productStock: 5,
    realPrice: 40000,
    discountRate: 62,
    discountPrice: 15000,
    startPickup: DateTime(2099, 1, 1, 15, 41),
    endPickup: DateTime(2099, 1, 1, 16, 41),
    photoUrl: '',
    avgRating: 0,
    reviewCount: 0,
    canReview: false,
  );

  static List<CartItem> items() => [CartItem(product: product())];
}
