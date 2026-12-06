import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sisabijak_mobile/common/constants/api_endpoints.dart';
import 'package:sisabijak_mobile/common/widgets/merchant_bottom_nav.dart';
import 'package:sisabijak_mobile/main.dart';
import 'package:sisabijak_mobile/modules/authentication/services/auth_service.dart';
import 'package:sisabijak_mobile/modules/catalog/models/product.dart';
import 'package:sisabijak_mobile/modules/landing/screens/landing_guest_page.dart';
import 'package:sisabijak_mobile/modules/catalog/screens/product_detail_page.dart';
import 'package:sisabijak_mobile/modules/landing/screens/home_consumer_page.dart';
import 'package:sisabijak_mobile/modules/order/models/cart_draft.dart';
import 'package:sisabijak_mobile/modules/order/screens/cart_checkout_page.dart';
import 'package:sisabijak_mobile/modules/order/screens/merchant_orders_page.dart';
import 'package:sisabijak_mobile/modules/order/screens/my_orders_page.dart';
import 'package:sisabijak_mobile/modules/order/screens/payment_page.dart';
import 'package:sisabijak_mobile/modules/order/screens/qr_validator_page.dart';
import 'package:sisabijak_mobile/modules/order/screens/simulator_bayar_page.dart';

Product product({String id = 'P1', int stock = 2, DateTime? endPickup}) =>
    Product(
      productId: id,
      productName: 'Roti $id',
      merchantName: 'Toko $id',
      address: 'Jl. Melati',
      productStock: stock,
      realPrice: 30000,
      discountRate: 50,
      discountPrice: 15000,
      startPickup: DateTime(2099, 1, 1, 18),
      endPickup: endPickup ?? DateTime(2099, 1, 1, 21),
      photoUrl: '',
      avgRating: 0,
      reviewCount: 0,
      canReview: false,
    );

void main() {
  const productId = 'CAT-CP1';
  const productPayload = {
    'product_id': productId,
    'product_name': 'Roti dari katalog',
    'merchant_name': 'Toko Katalog',
    'address': 'Jl. Melati',
    'product_stock': 2,
    'real_price': '30000.00',
    'discount_rate': '50.00',
    'discount_price': 15000,
    'start_pickup': '2099-01-01T18:00:00+07:00',
    'end_pickup': '2099-01-01T21:00:00+07:00',
    'photo_url': '',
    'avg_rating': 0.0,
    'review_count': 0,
    'can_review': false,
  };
  List<Map<String, dynamic>> orderPayload = [];
  int orderStatusCode = 200;
  int orderRequests = 0;

  http.Client mockClient() => MockClient((request) async {
    final path = request.url.path;
    Object payload;
    var status = 200;
    if (path == Uri.parse(ApiEndpoints.consumerOrders).path) {
      orderRequests++;
      payload = {'orders': orderPayload};
      status = orderStatusCode;
    } else if (path == Uri.parse(ApiEndpoints.profile).path) {
      payload = {
        'profile': {'username': 'Consumer'},
      };
    } else if (path == Uri.parse(ApiEndpoints.catalogProducts).path) {
      payload = [productPayload];
    } else if (path ==
        Uri.parse(ApiEndpoints.catalogProductDetail(productId)).path) {
      payload = productPayload;
    } else if (path == Uri.parse(ApiEndpoints.catalogReviews(productId)).path) {
      payload = [];
    } else {
      return http.Response('{"error":"Unexpected endpoint"}', 404);
    }
    return http.Response(
      jsonEncode(payload),
      status,
      headers: {'content-type': 'application/json'},
    );
  });

  // AuthService retains its HTTP client, so initialize it with a mock before
  // any screen uses it. Guest catalog calls also use the mock in a scoped zone.
  setUpAll(() {
    http.runWithClient(
      () => expect(AuthService.instance.isAuthenticated, isFalse),
      mockClient,
    );
  });
  setUp(() {
    orderPayload = [];
    orderStatusCode = 200;
    orderRequests = 0;
  });

  test('Cart merges products and enforces stock and quantity limits', () {
    final cart = CartDraft();
    addTearDown(cart.dispose);
    expect(cart.add(product()), isTrue);
    expect(cart.add(product()), isTrue);
    expect(cart.add(product()), isFalse);
    expect(cart.add(product(id: 'P2')), isTrue);
    expect(cart.items.length, 2);
    expect(cart.total, 45000);
    cart.setQuantity('P1', 0);
    expect(cart.items.first.quantity, 2);
    cart.setQuantity('P1', 1);
    expect(cart.total, 30000);
    cart.remove('P2');
    expect(cart.items.length, 1);
    expect(
      cart.add(product(id: 'expired', endPickup: DateTime(2000))),
      isFalse,
    );
    expect(cart.add(product(id: 'sold-out', stock: 0)), isFalse);
    for (var i = 0; i < 10; i++) {
      expect(cart.add(product(id: 'limit', stock: 50)), isTrue);
    }
    expect(cart.add(product(id: 'limit', stock: 50)), isFalse);
  });

  testWidgets('SisaBijak app opens the landing splash and onboarding', (
    tester,
  ) async {
    await tester.pumpWidget(const SisaBijakApp());
    expect(find.byType(SisaBijakApp), findsOneWidget);
    expect(find.byType(LandingGuestPage), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Daftar'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });

  testWidgets('Consumer can open orders, switch tabs, open cart and return', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HomeConsumerPage()));
    await tester.tap(find.text('Orders'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada pesanan aktif'), findsOneWidget);
    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada riwayat pesanan'), findsOneWidget);
    await tester.tap(find.byTooltip('Buka Keranjang'));
    await tester.pumpAndSettle();
    expect(find.text('Keranjang masih kosong'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Belum ada riwayat pesanan'), findsOneWidget);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Profil Saya'), findsOneWidget);
  });

  testWidgets('Cart quantity and payment summary retain the local draft', (
    tester,
  ) async {
    final cart = CartDraft();
    addTearDown(cart.dispose);
    cart.add(product());
    await tester.pumpWidget(MaterialApp(home: CartCheckoutPage(cart: cart)));
    await tester.ensureVisible(find.byTooltip('Tambah Roti P1'));
    await tester.tap(find.byTooltip('Tambah Roti P1'));
    await tester.pumpAndSettle();
    expect(cart.total, 30000);
    await tester.ensureVisible(find.text('Bayar Sekarang'));
    await tester.tap(find.text('Bayar Sekarang'));
    await tester.pumpAndSettle();
    expect(find.text('Total Rp30.000'), findsOneWidget);
    expect(find.text('Belum ada QR pembayaran'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Buat Pesanan'),
          )
          .onPressed,
      isNull,
    );
    await tester.scrollUntilVisible(
      find.text('Kembali ke Keranjang'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Kembali ke Keranjang'));
    await tester.pumpAndSettle();
    expect(cart.items.single.quantity, 2);
    await tester.scrollUntilVisible(
      find.byTooltip('Hapus'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byTooltip('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Keranjang masih kosong'), findsOneWidget);
  });

  testWidgets('Catalog Add to Cart opens cart using the same product', (
    tester,
  ) async {
    addTearDown(() => CartDraft.instance.remove(productId));
    await tester.pumpWidget(
      const MaterialApp(home: ProductDetailPage(productId: productId)),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add to Cart'));
    await tester.tap(find.text('Add to Cart'));
    await tester.pumpAndSettle();
    expect(find.text('Checkout'), findsOneWidget);
    expect(CartDraft.instance.items.single.product.productId, productId);
    expect(
      CartDraft.instance.items.single.product.merchantName,
      'Toko Katalog',
    );
  });

  testWidgets('Real consumer orders use the API, tabs and status filter', (
    tester,
  ) async {
    orderPayload = [
      for (final (status, name) in [
        ('pending', 'Roti menunggu'),
        ('paid', 'Roti siap klaim'),
        ('completed', 'Roti selesai'),
        ('expired', 'Roti kedaluwarsa'),
      ])
        {
          'payment_status': status,
          'product_name': name,
          'order_number': 'SB-$status',
          'merchant_name': 'Toko Katalog',
          'quantity': 1,
          'total_price': '15000.00',
          'created_at': '2099-01-01T18:00:00+07:00',
        },
    ];
    await tester.pumpWidget(const MaterialApp(home: MyOrdersPage()));
    await tester.pumpAndSettle();
    expect(orderRequests, 1);
    expect(find.text('Aktif (2)'), findsOneWidget);
    expect(find.text('Roti menunggu'), findsOneWidget);
    expect(find.text('Roti siap klaim'), findsOneWidget);
    expect(find.text('Roti selesai'), findsNothing);
    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    expect(find.text('Filter status pesanan:'), findsOneWidget);
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Selesai').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();
    expect(find.text('Roti selesai'), findsOneWidget);
    expect(find.text('Roti menunggu'), findsNothing);
    expect(find.text('Roti siap klaim'), findsNothing);
    expect(find.text('Roti kedaluwarsa'), findsNothing);
  });

  testWidgets('Orders can retry failed API requests; preview is isolated', (
    tester,
  ) async {
    orderStatusCode = 503;
    await tester.pumpWidget(
      const MaterialApp(home: MyOrdersPage(preview: true)),
    );
    await tester.pumpAndSettle();
    expect(orderRequests, 0);
    await tester.pumpWidget(
      const MaterialApp(home: MyOrdersPage(preview: false)),
    );
    await tester.pumpAndSettle();
    expect(orderRequests, 1);
    expect(find.text('Gagal memuat pesanan'), findsOneWidget);
    orderStatusCode = 200;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(orderRequests, 2);
    expect(find.text('Belum ada pesanan aktif'), findsOneWidget);
  });

  testWidgets('Merchant Orders uses the updated four-tab navigation', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: MerchantOrdersPage()));
    expect(
      tester
          .widget<MerchantBottomNav>(find.byType(MerchantBottomNav))
          .currentIndex,
      2,
    );
    expect(find.text('Products'), findsOneWidget);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Profil Merchant'), findsOneWidget);
  });

  testWidgets('Merchant tabs and claim page are connected', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: MerchantOrdersPage()));
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('Saldo belum tersedia'), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Cairkan Saldo'),
          )
          .onPressed,
      isNull,
    );
    await tester.ensureVisible(find.text('Validasi QR Klaim'));
    await tester.tap(find.text('Validasi QR Klaim'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Periksa Kode'));
    await tester.pumpAndSettle();
    expect(find.text('Masukkan kode klaim konsumen.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'SBPAY-ABC');
    await tester.tap(find.text('Periksa Kode'));
    await tester.pumpAndSettle();
    expect(find.text('Kode klaim harus diawali SBQR-.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'sbqr-1234abcd');
    await tester.tap(find.text('Periksa Kode'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('SBQR-1234ABCD'));
    expect(find.text('SBQR-1234ABCD'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Konfirmasi Klaim'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Konfirmasi Klaim'),
          )
          .onPressed,
      isNull,
    );
    await tester.tap(find.text('Kembali ke Pesanan Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Pesanan Masuk'), findsWidgets);
  });

  testWidgets('Admin can navigate between simulator and own profile', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SimulatorBayarPage()));
    expect(find.text('Simulator Pembayaran'), findsOneWidget);
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Profil Admin'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Simulator Pembayaran'), findsOneWidget);
  });

  testWidgets('All order screens fit a narrow mobile viewport', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final cart = CartDraft()..add(product());
    addTearDown(cart.dispose);
    for (final screen in <Widget>[
      CartCheckoutPage(cart: cart),
      const PaymentPage(),
      const MyOrdersPage(),
      const MerchantOrdersPage(),
      const QrValidatorPage(),
      const SimulatorBayarPage(),
    ]) {
      await tester.pumpWidget(MaterialApp(home: screen));
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: screen.runtimeType.toString(),
      );
    }
  });
}
