import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sisabijak_mobile/main.dart';
import 'package:sisabijak_mobile/modules/catalog/models/product.dart';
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

  testWidgets('App starts on the existing guest landing page', (tester) async {
    await tester.pumpWidget(const SisaBijakApp());
    expect(find.text('Selamat Datang di SisaBijak'), findsOneWidget);
  });

  testWidgets('Consumer can open orders, switch tabs, open cart and return', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HomeConsumerPage()));
    await tester.tap(find.text('Pesanan'));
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
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Profil Consumer'), findsOneWidget);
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
    await tester.ensureVisible(find.text('Lihat Ringkasan Pembayaran'));
    await tester.tap(find.text('Lihat Ringkasan Pembayaran'));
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
      find.text('Hapus'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Keranjang masih kosong'), findsOneWidget);
  });

  testWidgets('Catalog Pesan Sekarang opens cart using the same product', (
    tester,
  ) async {
    const productId = 'CAT-CP1';
    addTearDown(() => CartDraft.instance.remove(productId));
    final payload = {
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
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          const MaterialApp(home: ProductDetailPage(productId: productId)),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Pesan Sekarang'));
        await tester.tap(find.text('Pesan Sekarang'));
        await tester.pumpAndSettle();
        expect(find.text('Keranjang'), findsOneWidget);
        expect(CartDraft.instance.items.single.product.productId, productId);
        expect(
          CartDraft.instance.items.single.product.merchantName,
          'Toko Katalog',
        );
      },
      () => MockClient(
        (request) async => http.Response(
          jsonEncode(request.url.path.endsWith('/reviews/') ? [] : payload),
          200,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );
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
    await tester.tap(find.text('Validasi QR Klaim'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Periksa Format Kode'));
    await tester.pumpAndSettle();
    expect(find.text('Masukkan kode klaim konsumen.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'SBPAY-ABC');
    await tester.tap(find.text('Periksa Format Kode'));
    await tester.pumpAndSettle();
    expect(find.text('Kode klaim harus diawali SBQR-.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'sbqr-1234abcd');
    await tester.tap(find.text('Periksa Format Kode'));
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
    await tester.scrollUntilVisible(
      find.text('Kembali ke Pesanan Masuk'),
      200,
      scrollable: find.byType(Scrollable).first,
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
