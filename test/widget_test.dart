import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sisabijak_mobile/common/constants/api_endpoints.dart';
import 'package:sisabijak_mobile/common/utils/tab_slide_route.dart';
import 'package:sisabijak_mobile/common/widgets/merchant_bottom_nav.dart';
import 'package:sisabijak_mobile/common/widgets/user_profile_avatar.dart';
import 'package:sisabijak_mobile/main.dart';
import 'package:sisabijak_mobile/modules/authentication/screens/login_page.dart';
import 'package:sisabijak_mobile/modules/authentication/screens/register_page.dart';
import 'package:sisabijak_mobile/modules/authentication/services/auth_service.dart';
import 'package:sisabijak_mobile/modules/catalog/models/product.dart';
import 'package:sisabijak_mobile/modules/catalog/widgets/catalog_ui.dart';
import 'package:sisabijak_mobile/modules/landing/screens/landing_guest_page.dart';
import 'package:sisabijak_mobile/modules/catalog/screens/product_detail_page.dart';
import 'package:sisabijak_mobile/modules/consumer_profile/screens/consumer_profile_page.dart';
import 'package:sisabijak_mobile/modules/landing/screens/home_consumer_page.dart';
import 'package:sisabijak_mobile/modules/landing/screens/home_merchant_page.dart';
import 'package:sisabijak_mobile/modules/merchant_location/controllers/merchant_location_controller.dart';
import 'package:sisabijak_mobile/modules/merchant_location/models/merchant_dashboard_stats.dart';
import 'package:sisabijak_mobile/modules/merchant_location/repositories/merchant_location_repository.dart';
import 'package:sisabijak_mobile/modules/merchant_location/screens/merchant_map_page.dart';
import 'package:sisabijak_mobile/modules/merchant_location/services/device_location_service.dart';
import 'package:sisabijak_mobile/modules/merchant_location/services/google_maps_api_service.dart';
import 'package:sisabijak_mobile/modules/merchant_location/services/merchant_location_api_service.dart';
import 'package:sisabijak_mobile/modules/merchant_location/widgets/location_picker_sheet.dart';
import 'package:sisabijak_mobile/modules/merchant_location/widgets/merchant_location_header.dart';
import 'package:sisabijak_mobile/modules/merchant_location/widgets/merchant_stats_banner.dart';
import 'package:sisabijak_mobile/modules/merchant_product/models/merchant_product.dart';
import 'package:sisabijak_mobile/modules/merchant_product/screens/add_product_page.dart';
import 'package:sisabijak_mobile/modules/merchant_product/screens/edit_product_page.dart';
import 'package:sisabijak_mobile/modules/merchant_product/screens/my_products_page.dart';
import 'package:sisabijak_mobile/modules/merchant_product/services/merchant_product_service.dart';
import 'package:sisabijak_mobile/modules/order/models/cart_draft.dart';
import 'package:sisabijak_mobile/modules/order/screens/cart_checkout_page.dart';
import 'package:sisabijak_mobile/modules/order/screens/merchant_orders_page.dart';
import 'package:sisabijak_mobile/modules/order/screens/my_orders_page.dart';
import 'package:sisabijak_mobile/modules/order/screens/payment_page.dart';
import 'package:sisabijak_mobile/modules/order/screens/qr_scanner_page.dart';
import 'package:sisabijak_mobile/modules/order/screens/simulator_bayar_page.dart';
import 'package:sisabijak_mobile/modules/order/widgets/consumer_order_card.dart';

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
  List<Map<String, dynamic>> merchantIncomingPayload = [];
  List<Map<String, dynamic>> merchantHistoryPayload = [];
  int merchantBalance = 0;
  bool merchantClaimReady = false;
  int orderStatusCode = 200;
  int orderRequests = 0;
  String mockUsername = 'Consumer';
  String mockRole = 'consumer';
  String mockPhoneNumber = '+628123456789';
  String mockProfilePhotoUrl = '';
  int mockCompletedOrders = 0;
  int accountProfileRequests = 0;
  int accountProfilePostRequests = 0;
  bool lastProfileUploadWasMultipart = false;
  bool lastProductUploadWasMultipart = false;
  String lastProductUploadBody = '';

  http.Client mockClient() => MockClient((request) async {
    final path = request.url.path;
    Object payload;
    var status = 200;
    if (path == Uri.parse(ApiEndpoints.consumerOrders).path) {
      orderRequests++;
      payload = {'orders': orderPayload};
      status = orderStatusCode;
    } else if (path == Uri.parse(ApiEndpoints.register).path) {
      status = 201;
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final createdUsername = body['username']?.toString().trim() ?? 'new_user';
      payload = {
        'status': true,
        'message': 'Account created successfully. Please sign in.',
        'username': createdUsername,
        'role': 'consumer',
      };
    } else if (path == Uri.parse(ApiEndpoints.login).path) {
      payload = {
        'status': true,
        'message': 'Welcome!',
        'token': 'test-token-123',
        'username': mockUsername,
        'role': mockRole,
        'user': {
          'id': 1,
          'username': mockUsername,
          'email': 'test@sisabijak.id',
          'first_name': '',
          'last_name': '',
          'role': mockRole,
          'profile_photo_url': mockProfilePhotoUrl,
          'is_staff': false,
          'is_superuser': false,
        },
      };
    } else if (path == Uri.parse(ApiEndpoints.consumerEditProfile).path ||
        (path == Uri.parse(ApiEndpoints.accountProfile).path &&
            request.method == 'POST')) {
      if (path == Uri.parse(ApiEndpoints.accountProfile).path) {
        accountProfilePostRequests++;
      }
      final isMultipart =
          request.headers['content-type']?.contains('multipart/form-data') ??
          false;
      lastProfileUploadWasMultipart = isMultipart;
      if (isMultipart) {
        final rawBody = String.fromCharCodes(request.bodyBytes);
        final fileMatch = RegExp(r'filename="([^"]+)"').firstMatch(rawBody);
        final uploadedName = fileMatch?.group(1) ?? 'avatar.png';
        mockProfilePhotoUrl =
            '${ApiEndpoints.baseUrl}/media/profile_photos/$uploadedName';
        payload = {
          'success': true,
          'message': 'Profile updated successfully.',
          'profile': {
            'username': mockUsername,
            'phone_number': mockPhoneNumber,
            'profile_photo_url': mockProfilePhotoUrl,
            'total_orders_completed': mockCompletedOrders,
          },
          'user': {
            'id': 1,
            'username': mockUsername,
            'email': 'test@sisabijak.id',
            'first_name': '',
            'last_name': '',
            'role': mockRole,
            'profile_photo_url': mockProfilePhotoUrl,
            'is_staff': mockRole == 'admin',
            'is_superuser': mockRole == 'admin',
          },
        };
      } else {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        if (body.containsKey('new_password')) {
          payload = {
            'success': true,
            'message': 'Password updated successfully.',
          };
        } else {
          final nextUsername = body['username']?.toString().trim();
          if (nextUsername != null && nextUsername.isNotEmpty) {
            mockUsername = nextUsername;
          }
          if (body.containsKey('phone_number')) {
            final rawPhone = body['phone_number'].toString().trim();
            mockPhoneNumber = rawPhone.isEmpty
                ? ''
                : (rawPhone.startsWith('+62') ? rawPhone : '+62$rawPhone');
          }
          if (body['remove_profile_photo'] == true) {
            mockProfilePhotoUrl = '';
          }
          payload = {
            'success': true,
            'message': 'Profile updated successfully.',
            'profile': {
              'username': mockUsername,
              'phone_number': mockPhoneNumber,
              'profile_photo_url': mockProfilePhotoUrl,
              'total_orders_completed': mockCompletedOrders,
            },
          };
        }
      }
    } else if (path == Uri.parse(ApiEndpoints.profile).path ||
        path == Uri.parse(ApiEndpoints.accountProfile).path) {
      if (path == Uri.parse(ApiEndpoints.accountProfile).path) {
        accountProfileRequests++;
      }
      payload = {
        'status': true,
        'is_authenticated': true,
        'role': mockRole,
        'username': mockUsername,
        'phone_number': mockPhoneNumber,
        'profile_photo_url': mockProfilePhotoUrl,
        'total_orders_completed': mockCompletedOrders,
        'profile': {
          'username': mockUsername,
          'phone_number': mockPhoneNumber,
          'profile_photo_url': mockProfilePhotoUrl,
          'total_orders_completed': mockCompletedOrders,
        },
        'user': {
          'id': 1,
          'username': mockUsername,
          'email': 'test@sisabijak.id',
          'first_name': '',
          'last_name': '',
          'role': mockRole,
          'profile_photo_url': mockProfilePhotoUrl,
          'is_staff': mockRole == 'admin',
          'is_superuser': mockRole == 'admin',
        },
      };
    } else if (path == Uri.parse(ApiEndpoints.orderCheckout).path) {
      status = 201;
      payload = {
        'status': true,
        'order_id': 1,
        'order_number': 'SB-261209-001',
        'payment_reference': 'SBPAY-TEST1234',
        'payment_status': 'pending',
        'payment_status_label': 'Awaiting payment',
        'total': 30000,
        'items': [],
      };
    } else if (path == Uri.parse(ApiEndpoints.orderMerchant).path) {
      payload = {
        'status': true,
        'balance': merchantBalance,
        'incoming_orders': merchantIncomingPayload,
        'history_orders': merchantHistoryPayload,
      };
    } else if (path == Uri.parse(ApiEndpoints.orderMerchantValidate).path) {
      if (request.method == 'POST') {
        payload = {
          'status': true,
          'message': 'QR valid. Order completed and merchant balance updated.',
          'claim_code': 'SBQR-READY99',
        };
      } else {
        final code = (request.url.queryParameters['code'] ?? 'SBQR-1234ABCD')
            .toUpperCase();
        payload = {
          'status': true,
          'claim_code': code,
          'order_number': 'SB-261209-099',
          'payment_status': merchantClaimReady ? 'paid' : 'completed',
          'pickup_deadline': '2099-01-01T21:00:00+07:00',
          'can_claim': merchantClaimReady,
          'buyer_name': 'Consumer',
          'total_price': 15000,
          'items': merchantClaimReady
              ? [
                  {
                    'product_name': 'Roti siap klaim',
                    'quantity': 1,
                    'total_price': 15000,
                  },
                ]
              : [],
        };
      }
    } else if (path == Uri.parse(ApiEndpoints.merchantProductsList).path) {
      payload = [productPayload];
    } else if (path == Uri.parse(ApiEndpoints.catalogProducts).path) {
      payload = [productPayload];
    } else if (path ==
        Uri.parse(ApiEndpoints.catalogProductDetail(productId)).path) {
      payload = productPayload;
    } else if (path == Uri.parse(ApiEndpoints.catalogReviews(productId)).path) {
      payload = [];
    } else if (path == Uri.parse(ApiEndpoints.merchantProductCreate).path ||
        path == Uri.parse(ApiEndpoints.merchantProductUpdate(productId)).path) {
      lastProductUploadWasMultipart =
          request.headers['content-type']?.contains('multipart/form-data') ??
          false;
      lastProductUploadBody = String.fromCharCodes(request.bodyBytes);
      payload = {'status': true, 'data': productPayload};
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
    http.runWithClient(() {
      expect(AuthService.instance.isAuthenticated, isFalse);
      expect(MerchantProductService.instance, isNotNull);
    }, mockClient);
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    orderPayload = [];
    merchantIncomingPayload = [];
    merchantHistoryPayload = [];
    merchantBalance = 0;
    merchantClaimReady = false;
    orderStatusCode = 200;
    orderRequests = 0;
    mockUsername = 'Consumer';
    mockRole = 'consumer';
    mockPhoneNumber = '+628123456789';
    mockProfilePhotoUrl = '';
    mockCompletedOrders = 0;
    accountProfileRequests = 0;
    accountProfilePostRequests = 0;
    lastProfileUploadWasMultipart = false;
    lastProductUploadWasMultipart = false;
    lastProductUploadBody = '';
    AuthService.instance.clearSession();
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
    expect(find.text('Register'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('Consumer can open orders, switch tabs, open cart and return', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: HomeConsumerPage()));
    await tester.tap(find.text('Orders'));
    await tester.pumpAndSettle();
    expect(find.text('My Orders'), findsOneWidget);
    expect(find.text('No orders yet'), findsOneWidget);
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('My Orders'), findsOneWidget);
    expect(find.text('Your order history will appear\nhere.'), findsOneWidget);
    await tester.tap(find.byType(CatalogTopBarButton));
    await tester.pumpAndSettle();
    expect(find.text('Your cart is empty'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('My Orders'), findsOneWidget);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('My profile'), findsOneWidget);
  });

  testWidgets('Cart quantity and checkout navigate to payment QR screen', (
    tester,
  ) async {
    final cart = CartDraft();
    addTearDown(cart.dispose);
    cart.add(product());
    await tester.pumpWidget(MaterialApp(home: CartCheckoutPage(cart: cart)));
    await tester.ensureVisible(find.byTooltip('Increase Roti P1'));
    await tester.tap(find.byTooltip('Increase Roti P1'));
    await tester.pumpAndSettle();
    expect(cart.total, 30000);
    await tester.scrollUntilVisible(
      find.byTooltip('Remove'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byTooltip('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('Your cart is empty'), findsOneWidget);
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
    expect(find.text('Cart'), findsOneWidget);
    expect(CartDraft.instance.items.single.product.productId, productId);
    expect(
      CartDraft.instance.items.single.product.merchantName,
      'Toko Katalog',
    );
    await tester.tap(find.text('Checkout (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Checkout'), findsOneWidget);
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
          'address': 'Jl. Melati No. 12, Bandung',
          'pickup_deadline': '2099-01-01T21:00:00+07:00',
        },
    ];
    await tester.pumpWidget(const MaterialApp(home: MyOrdersPage()));
    await tester.pumpAndSettle();
    expect(orderRequests, 1);
    expect(find.text('Active (2)'), findsOneWidget);
    expect(find.text('Roti menunggu'), findsOneWidget);
    expect(find.text('Roti selesai'), findsNothing);
    expect(find.byType(ConsumerOrderCard), findsWidgets);
    expect(find.text('Awaiting payment'), findsOneWidget);
    expect(find.text('Jl. Melati No. 12, Bandung'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Roti siap klaim'),
      250,
      scrollable: find.descendant(
        of: find.byKey(const PageStorageKey('orders-active')),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Ready for pickup'), findsOneWidget);
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('My Orders'), findsOneWidget);
    await tester.tap(find.byTooltip('Filter order status'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Completed').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply filter'));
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
    expect(find.text('Unable to load orders'), findsOneWidget);
    orderStatusCode = 200;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(orderRequests, 2);
    expect(find.text('No orders yet'), findsOneWidget);
  });

  testWidgets('Order search filters server data and can be cleared', (
    tester,
  ) async {
    orderPayload = [
      for (final name in ['Roti cokelat', 'Donat gula'])
        {
          'order_number': 'SB-$name',
          'payment_status': 'pending',
          'product_name': name,
          'merchant_name': 'Toko Katalog',
          'quantity': 1,
          'total_price': '15000.00',
        },
    ];
    await tester.pumpWidget(const MaterialApp(home: MyOrdersPage()));
    await tester.pumpAndSettle();
    expect(find.byType(CatalogTopBar), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'cokelat');
    await tester.pumpAndSettle();
    expect(find.text('Roti cokelat'), findsOneWidget);
    expect(find.text('Donat gula'), findsNothing);
    await tester.enterText(find.byType(TextField), 'tidak ditemukan');
    await tester.pumpAndSettle();
    expect(find.text('No matching orders'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Donat gula'),
      250,
      scrollable: find.descendant(
        of: find.byKey(const PageStorageKey('orders-active')),
        matching: find.byType(Scrollable),
      ),
    );
    expect(find.text('Donat gula'), findsOneWidget);
    expect(orderRequests, 1);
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
    expect(find.text('My profile'), findsOneWidget);
  });

  testWidgets('Merchant tabs and direct Claim QR actions are connected', (
    tester,
  ) async {
    final pngBytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
    );
    final fakePicker = _FakeFilePicker()
      ..onPickFiles = (type) async => FilePickerResult([
        PlatformFile(
          name: 'SBQR-UPLOAD99.png',
          size: pngBytes.length,
          bytes: pngBytes,
        ),
      ]);
    FilePicker.platform = fakePicker;

    await tester.pumpWidget(const MaterialApp(home: MerchantOrdersPage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('Rp. 0'), findsWidgets);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Disburse'))
          .onPressed,
      isNull,
    );
    await tester.tap(find.text('Claim'));
    await tester.pumpAndSettle();

    // Direct inline validation on Claim tab (no separate Validate Claim QR page).
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a customer claim code.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'SBQR-XXXXXXXX'),
      'SBPAY-ABC',
    );
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(find.text('Claim codes must start with SBQR-.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'SBQR-XXXXXXXX'),
      'sbqr-1234abcd',
    );
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(find.text('Order Details: SBQR-1234ABCD'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Claim'))
          .onPressed,
      isNull,
    );

    // Scan QR Claim button sits directly above Upload QR Claim button.
    final scanTop = tester.getTopLeft(find.text('Scan QR Claim')).dy;
    final uploadTop = tester.getTopLeft(find.text('Upload QR Claim')).dy;
    expect(scanTop, lessThan(uploadTop));

    // Upload QR Claim extracts SBQR code from selected image and loads details inline.
    await tester.tap(find.text('Upload QR Claim'));
    await tester.pumpAndSettle();
    expect(find.text('Order Details: SBQR-UPLOAD99'), findsOneWidget);
    expect(find.text('Validate Claim QR'), findsNothing);
  });

  testWidgets(
    'Admin uses Payment Simulator without bottom nav and can open logout',
    (tester) async {
      mockUsername = 'AdminUser';
      mockRole = 'admin';
      await AuthService.instance.login(
        username: 'AdminUser',
        password: 'password123',
      );

      await tester.pumpWidget(
        const MaterialApp(home: SimulatorBayarPage(preview: false)),
      );
      expect(find.text('Payment Simulator'), findsWidgets);
      expect(find.text('Profile'), findsNothing);
      // Initial status before any QR upload/scan must be empty ('—'), not 'Ready to confirm'.
      expect(find.text('Ready to confirm'), findsNothing);
      expect(find.text('—'), findsNWidgets(5));

      await tester.tap(find.byTooltip('Logout'));
      await tester.pumpAndSettle();
      expect(find.text('Logout?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Payment Simulator'), findsWidgets);

      // Admin can open ProductDetailPage (from Catalog) without Cart or Add to Cart button.
      await tester.pumpWidget(
        const MaterialApp(home: ProductDetailPage(productId: productId)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Roti dari katalog'), findsOneWidget);
      expect(find.text('Add to Cart'), findsNothing);
      expect(find.byIcon(Icons.shopping_cart_outlined), findsNothing);
    },
  );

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

  testWidgets(
    'Claim QR download saves PNG via FilePicker and falls back to clipboard on failure',
    (tester) async {
      final copiedTexts = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              final args = call.arguments as Map?;
              final text = args?['text']?.toString();
              if (text != null) copiedTexts.add(text);
            }
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      final tempDir = Directory.systemTemp.createTempSync('sisabijak_qr_');
      addTearDown(() {
        try {
          if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
        } catch (_) {}
      });
      final savedFile = File('${tempDir.path}/SBQR-TEST1234.png');

      final fakePicker = _FakeFilePicker();
      FilePicker.platform = fakePicker;

      orderPayload = [
        {
          'id': 42,
          'payment_status': 'paid',
          'product_name': 'Roti siap klaim',
          'order_number': 'SB-paid',
          'merchant_name': 'Toko Katalog',
          'quantity': 1,
          'total_price': '15000.00',
          'claim_qr_code': 'SBQR-TEST1234',
          'created_at': '2099-01-01T18:00:00+07:00',
          'address': 'Jl. Melati No. 12, Bandung',
          'pickup_deadline': '2099-01-01T21:00:00+07:00',
        },
      ];

      await tester.pumpWidget(const MaterialApp(home: MyOrdersPage()));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Show Claim QR'));
      await tester.tap(find.text('Show Claim QR'));
      await tester.pumpAndSettle();
      expect(find.text('Claim QR Code'), findsOneWidget);

      // 1. Failure path -> copies claim code to clipboard & shows feedback.
      fakePicker.onSaveFile = () async => throw Exception('picker unavailable');
      await tester.ensureVisible(find.text('Download Claim QR'));
      await tester.tap(find.text('Download Claim QR'));
      await tester.pumpAndSettle();
      expect(copiedTexts, contains('SBQR-TEST1234'));
      expect(find.text('Claim QR code copied to clipboard.'), findsWidgets);

      // 2. Cancelled path -> shows cancelled notice without overwriting clipboard.
      copiedTexts.clear();
      fakePicker.onSaveFile = () async => null;
      await tester.tap(find.text('Download Claim QR'));
      await tester.pumpAndSettle();
      expect(copiedTexts, isEmpty);
      expect(find.text('Download cancelled.'), findsOneWidget);

      // 3. Saved path -> writes valid PNG file & shows confirmation.
      fakePicker.onSaveFile = () async => savedFile.path;
      await tester.runAsync(() async {
        await tester.tap(find.text('Download Claim QR'));
        for (var i = 0; i < 40; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 25));
          if (savedFile.existsSync()) {
            try {
              final probe = savedFile.openSync(mode: FileMode.append);
              probe.closeSync();
              break;
            } on FileSystemException {
              // File is still being flushed/closed by writeAsBytes.
            }
          }
        }
        await Future<void>.delayed(const Duration(milliseconds: 25));
      });
      await tester.pumpAndSettle();
      expect(savedFile.existsSync(), isTrue);
      final bytes = savedFile.readAsBytesSync();
      expect(bytes.take(8).toList(), [
        0x89,
        0x50,
        0x4E,
        0x47,
        0x0D,
        0x0A,
        0x1A,
        0x0A,
      ]);
      expect(find.text('Downloaded SBQR-TEST1234.png'), findsWidgets);
    },
  );

  test('Cart enforces backend 15-minute pickup cutoff rule', () {
    final cart = CartDraft();
    addTearDown(cart.dispose);

    final tooSoon = product(
      id: 'soon',
      endPickup: DateTime.now().add(const Duration(minutes: 10)),
    );
    expect(tooSoon.isPickupAvailable, isFalse);
    expect(cart.add(tooSoon), isFalse);

    final valid = product(
      id: 'valid',
      endPickup: DateTime.now().add(const Duration(minutes: 20)),
    );
    expect(valid.isPickupAvailable, isTrue);
    expect(cart.add(valid), isTrue);
  });

  testWidgets(
    'EditProfilePage refreshes currentUser on save and clears stack on tab switch',
    (tester) async {
      await AuthService.instance.login(
        username: 'Consumer',
        password: 'password123',
      );
      expect(AuthService.instance.currentUser?.username, 'Consumer');

      await tester.pumpWidget(const MaterialApp(home: ConsumerProfilePage()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Edit profile'));
      await tester.pumpAndSettle();
      expect(find.text('Edit profile'), findsOneWidget);

      // Update username & save -> should refresh AuthService.instance.currentUser.
      final usernameField = find.widgetWithText(TextField, 'Consumer');
      await tester.enterText(usernameField, 'ConsumerBaru');
      await tester.ensureVisible(find.text('Save profile'));
      await tester.tap(find.text('Save profile'));
      await tester.pumpAndSettle();

      expect(AuthService.instance.currentUser?.username, 'ConsumerBaru');
      expect(accountProfileRequests, greaterThanOrEqualTo(1));

      // Re-open EditProfilePage, then switch tab via bottom nav -> clears stack.
      await tester.tap(find.text('Edit profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Orders'));
      await tester.pumpAndSettle();

      expect(find.text('My Orders'), findsOneWidget);
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      expect(navigator.canPop(), isFalse);
    },
  );

  testWidgets(
    'AddProductPage and EditProductPage pick photo via FilePicker and upload multipart',
    (tester) async {
      // Minimal valid 1x1 transparent PNG bytes.
      final pngBytes = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
      );
      FileType? capturedType;
      final fakePicker = _FakeFilePicker()
        ..onPickFiles = (type) async {
          capturedType = type;
          return FilePickerResult([
            PlatformFile(
              name: 'roti_iphone.heic',
              size: pngBytes.length,
              bytes: pngBytes,
            ),
          ]);
        };
      FilePicker.platform = fakePicker;

      // 1. AddProductPage picks HEIC/gallery photo via FileType.image without placeholder SnackBar.
      await tester.pumpWidget(const MaterialApp(home: AddProductPage()));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.textContaining('Upload your product picture here'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.textContaining('Upload your product picture here'));
      await tester.pumpAndSettle();

      expect(capturedType, FileType.image);
      expect(find.textContaining('roti_iphone.heic'), findsOneWidget);
      expect(find.textContaining('image_picker'), findsNothing);

      // 2. EditProductPage picks replacement photo and submits multipart request.
      fakePicker.onPickFiles = (type) async {
        capturedType = type;
        return FilePickerResult([
          PlatformFile(
            name: 'roti_baru.png',
            size: pngBytes.length,
            bytes: pngBytes,
          ),
        ]);
      };
      final initialMerchantProduct = MerchantProduct(
        productId: productId,
        productName: 'Roti Lama',
        merchantName: 'Toko Katalog',
        address: 'Jl. Melati',
        productStock: 5,
        productStatus: MerchantProduct.statusAvailable,
        realPrice: 30000,
        discountRate: 50,
        discountPrice: 15000,
        startPickup: DateTime(2099, 1, 1, 18),
        endPickup: DateTime(2099, 1, 1, 21),
        photoUrl: '',
      );

      await tester.pumpWidget(
        MaterialApp(home: EditProductPage(product: initialMerchantProduct)),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.textContaining('Upload your product picture here'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.textContaining('Upload your product picture here'));
      await tester.pumpAndSettle();
      expect(find.textContaining('roti_baru.png'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Save'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(lastProductUploadWasMultipart, isTrue);
      expect(lastProductUploadBody, contains('name="product_photo"'));
      expect(lastProductUploadBody, contains('filename="roti_baru.png"'));
    },
  );

  testWidgets(
    'Merchant profile displays phone and completed orders, and edits via /account-profile/',
    (tester) async {
      mockUsername = 'RotiKita';
      mockRole = 'merchant';
      mockPhoneNumber = '+628123456789';
      mockCompletedOrders = 7;

      await AuthService.instance.login(
        username: 'RotiKita',
        password: 'password123',
      );

      await tester.pumpWidget(
        const MaterialApp(home: ConsumerProfilePage(isMerchant: true)),
      );
      await tester.pumpAndSettle();

      expect(find.text('RotiKita'), findsOneWidget);
      expect(find.text('+628123456789'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);

      // Open EditProfilePage(isMerchant: true) -> should pre-fill phone & username.
      await tester.tap(find.text('Edit profile'));
      await tester.pumpAndSettle();
      expect(find.text('Current username: RotiKita'), findsOneWidget);
      expect(find.widgetWithText(TextField, '+628123456789'), findsOneWidget);

      // Save updated phone & username -> posts to /account-profile/ (not /consumer/edit-profile/).
      await tester.enterText(
        find.widgetWithText(TextField, '+628123456789'),
        '8129998887',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'RotiKita'),
        'RotiKitaBaru',
      );
      await tester.ensureVisible(find.text('Save profile'));
      await tester.tap(find.text('Save profile'));
      await tester.pumpAndSettle();

      expect(accountProfilePostRequests, 1);
      expect(AuthService.instance.currentUser?.username, 'RotiKitaBaru');
      expect(find.text('RotiKitaBaru'), findsOneWidget);
      expect(find.text('+628129998887'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);

      // Re-open EditProfilePage & change password via /account-profile/.
      await tester.tap(find.text('Edit profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Password'));
      await tester.pumpAndSettle();

      final passwordFields = find.byType(TextField);
      await tester.enterText(passwordFields.at(0), 'OldPassword123!');
      await tester.enterText(passwordFields.at(1), 'NewPassword456!');
      await tester.enterText(passwordFields.at(2), 'NewPassword456!');
      await tester.ensureVisible(find.text('Change password'));
      await tester.tap(find.text('Change password'));
      await tester.pumpAndSettle();

      expect(accountProfilePostRequests, 2);
      expect(find.text('Password changed successfully.'), findsOneWidget);
    },
  );

  testWidgets(
    'Landing stats banner uses real API stats without hardcoded 142, 19.6, or +12 new',
    (tester) async {
      final requestedPaths = <String>[];
      final landingMockClient = MockClient((request) async {
        requestedPaths.add(request.url.path);
        if (request.url.path == Uri.parse(ApiEndpoints.landing).path) {
          return http.Response(
            jsonEncode({
              'user_role': 'consumer',
              'is_authenticated': true,
              'daily_deals': [
                {
                  'id': 'PRD-HIGH',
                  'product_id': 'PRD-HIGH',
                  'product_name': 'Pastry Box',
                  'merchant_name': 'Roti Baru',
                  'original_price': 50000,
                  'discounted_price': 20000,
                  'discount_percentage': 60,
                  'product_stock': 3,
                  'address': 'Jl. Margonda Raya No. 1',
                  'start_pickup': '2099-01-01T18:00:00+07:00',
                  'end_pickup': '2099-01-01T21:00:00+07:00',
                },
              ],
              'nearby_merchants': [
                {
                  'id_merchant': 'm-1',
                  'name_merchant': 'Roti Baru',
                  'address': 'Jl. Margonda Raya No. 1',
                  'latitude': -6.369028,
                  'longitude': 106.828712,
                },
              ],
              'environment_stats': {
                'available_packages': 1,
                'active_merchants': 9,
                'new_merchants': 3,
                'max_discount_percent': 60,
                'estimated_co2_saved_kg': 2.5,
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path ==
            Uri.parse(ApiEndpoints.landingDailyDeals).path) {
          return http.Response(
            jsonEncode([
              {
                'id': 'PRD-HIGH',
                'product_id': 'PRD-HIGH',
                'product_name': 'Pastry Box',
                'merchant_name': 'Roti Baru',
                'original_price': 50000,
                'discounted_price': 20000,
                'discount_percentage': 60,
                'product_stock': 3,
                'address': 'Jl. Margonda Raya No. 1',
                'start_pickup': '2099-01-01T18:00:00+07:00',
                'end_pickup': '2099-01-01T21:00:00+07:00',
              },
            ]),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path ==
            Uri.parse(ApiEndpoints.merchantLocationsDrf).path) {
          return http.Response(
            jsonEncode([
              {
                'id_merchant': 'm-1',
                'name_merchant': 'Roti Baru',
                'address': 'Jl. Margonda Raya No. 1',
                'latitude': -6.369028,
                'longitude': 106.828712,
              },
            ]),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        if (request.url.path == Uri.parse(ApiEndpoints.catalogProducts).path) {
          return http.Response(
            '[]',
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('{"error":"not found"}', 404);
      });

      final apiService = MerchantLocationApiService(client: landingMockClient);
      final repository = MerchantLocationRepository(apiService: apiService);
      final controller = MerchantLocationController(repository: repository);
      addTearDown(controller.dispose);

      // Before loading: default stats are 0, never hardcoded 142 / 19.6 / 45.
      expect(controller.stats.joinedMerchants, 0);
      expect(controller.stats.newMerchants, 0);
      expect(controller.stats.carbonPreventedKg, 0.0);
      expect(controller.maxDiscountPercent, 0);

      await controller.initialize();

      // Should call canonical endpoints directly (no 404 /api/v1/landing/ requests).
      expect(requestedPaths, contains('/landing/'));
      expect(requestedPaths, contains('/landing/daily-deals/'));
      expect(requestedPaths, contains('/merchants/locations/'));
      expect(requestedPaths, isNot(contains('/api/v1/landing/')));
      expect(requestedPaths, isNot(contains('/api/v1/merchants/locations/')));

      expect(controller.stats.joinedMerchants, 9);
      expect(controller.stats.newMerchants, 3);
      expect(controller.stats.carbonPreventedKg, 2.5);
      expect(controller.maxDiscountPercent, 60);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MerchantStatsBanner(
              stats: controller.stats,
              nearbyCount: controller.nearbyWithinRadiusCount,
              radiusKm: controller.selectedRadiusKm,
              availableDealsCount: controller.availableDealsCount,
              maxDiscountPercent: controller.maxDiscountPercent,
            ),
          ),
        ),
      );

      expect(find.text('9'), findsOneWidget);
      expect(find.text('+3 new'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('pack ready'), findsOneWidget);
      expect(find.text('Up to 60% off today'), findsOneWidget);
      expect(find.text('142'), findsNothing);
      expect(find.text('+12 new'), findsNothing);

      // Empty stats: hides +X new badge and shows 'No active deals today'.
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MerchantStatsBanner(
              stats: MerchantDashboardStats.empty(),
              nearbyCount: 0,
              radiusKm: 5,
              availableDealsCount: 0,
              maxDiscountPercent: 0,
            ),
          ),
        ),
      );

      expect(find.text('0'), findsNWidgets(2));
      expect(find.textContaining('new'), findsNothing);
      expect(find.text('No active deals today'), findsOneWidget);
    },
  );

  testWidgets(
    'Guest Register -> Login here and successful registration navigate to LoginPage, not LandingGuestPage',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: LandingGuestPage(skipSplash: true)),
      );
      await tester.pump();

      // 1. Guest taps Register from LandingGuestPage -> opens RegisterPage.
      await tester.tap(find.text('Register'));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterPage), findsOneWidget);
      expect(find.text('← Back'), findsOneWidget);

      // 2. Tapping "Login here" navigates to LoginPage (not back to LandingGuestPage).
      await tester.ensureVisible(find.text('Login here'));
      await tester.tap(find.text('Login here'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(LandingGuestPage), findsNothing);

      // 3. Tapping "Register here" replaces with RegisterPage.
      await tester.ensureVisible(find.text('Register here'));
      await tester.tap(find.text('Register here'));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterPage), findsOneWidget);

      // 4. Completing registration navigates directly to LoginPage with username pre-filled.
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'new_eco_user');
      await tester.enterText(fields.at(1), 'SecurePass123!');
      await tester.enterText(fields.at(2), 'SecurePass123!');
      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Register'),
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Register'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(LandingGuestPage), findsNothing);
      expect(find.widgetWithText(TextField, 'new_eco_user'), findsOneWidget);

      // 5. Tapping "← Back" from LoginPage returns cleanly to LandingGuestPage (not a homepage).
      await tester.tap(find.text('← Back'));
      await tester.pumpAndSettle();
      expect(find.byType(LandingGuestPage), findsOneWidget);
      expect(find.byType(HomeConsumerPage), findsNothing);
    },
  );

  testWidgets(
    'Register enforces 8-char password, persistent session restores login, and splash uses English',
    (tester) async {
      // 1. RegisterPage rejects password shorter than 8 characters client-side.
      await tester.pumpWidget(const MaterialApp(home: RegisterPage()));
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'short_user');
      await tester.enterText(fields.at(1), '1234567');
      await tester.enterText(fields.at(2), '1234567');
      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Register'),
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Register'));
      await tester.pumpAndSettle();

      expect(
        find.text('Password must be at least 8 characters long.'),
        findsOneWidget,
      );
      expect(find.byType(RegisterPage), findsOneWidget);

      // 2. Login persists token + user to SharedPreferences and restoreSession restores it.
      mockUsername = 'PersistentAdmin';
      mockRole = 'admin';
      final loginRes = await AuthService.instance.login(
        username: 'PersistentAdmin',
        password: 'StrongPassword123!',
      );
      expect(loginRes.status, isTrue);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('sisabijak_auth_token'), 'test-token-123');
      expect(
        prefs.getString('sisabijak_auth_user'),
        contains('PersistentAdmin'),
      );

      // Simulate fresh AuthService instance after app restart (using same mockClient).
      final freshAuth = AuthService(client: mockClient());
      expect(freshAuth.isAuthenticated, isFalse);
      final restored = await freshAuth.restoreSession();
      expect(restored, isTrue);
      expect(freshAuth.currentUser?.username, 'PersistentAdmin');
      expect(freshAuth.role, 'admin');

      // LandingGuestPage auto-redirects authenticated persisted user to role home.
      await tester.pumpWidget(
        const MaterialApp(home: LandingGuestPage(skipSplash: true)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SimulatorBayarPage), findsOneWidget);
      expect(find.byType(LandingGuestPage), findsNothing);

      // Logout clears persisted storage; guest sees English splash & onboarding tooltip.
      await AuthService.instance.logout();
      expect(prefs.getString('sisabijak_auth_token'), isNull);
      expect(prefs.getString('sisabijak_auth_user'), isNull);

      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: const LandingGuestPage(skipSplash: true),
        ),
      );
      await tester.pump();
      expect(find.byType(LandingGuestPage), findsOneWidget);
      expect(find.byTooltip('Next slide'), findsOneWidget);
    },
  );

  testWidgets(
    'Merchant Orders shows incoming_orders, Claim Success -> History order, and clears sub-page back stack',
    (tester) async {
      merchantBalance = 15000;
      merchantClaimReady = true;
      merchantIncomingPayload = [
        {
          'id': 99,
          'order_number': 'SB-261209-099',
          'buyer_name': 'Ayu',
          'product_name': 'Roti siap klaim',
          'quantity': 1,
          'total_price': 15000,
          'payment_status': 'paid',
          'claim_qr_code': 'SBQR-READY99',
          'pickup_deadline': '2099-01-01T21:00:00+07:00',
          'created_at': '2099-01-01T18:00:00+07:00',
        },
      ];
      merchantHistoryPayload = [
        {
          'id': 88,
          'order_number': 'SB-261209-088',
          'buyer_name': 'Budi',
          'product_name': 'Croissant Selesai',
          'quantity': 2,
          'total_price': 30000,
          'payment_status': 'completed',
          'claim_qr_code': 'SBQR-DONE88',
          'pickup_deadline': '2099-01-01T21:00:00+07:00',
          'created_at': '2099-01-01T18:00:00+07:00',
        },
      ];

      await tester.pumpWidget(const MaterialApp(home: MerchantOrdersPage()));
      await tester.pumpAndSettle();

      // 1. Incoming orders from API are visible on Claim tab.
      expect(find.text('Incoming Orders (1)'), findsOneWidget);
      expect(find.text('Roti siap klaim (1)'), findsOneWidget);

      // 2. Submit claim code -> shows Order Number, Ready to claim, Pickup Deadline -> Claim -> Claim Success -> History.
      await tester.enterText(
        find.widgetWithText(TextField, 'SBQR-XXXXXXXX'),
        'SBQR-READY99',
      );
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();

      expect(find.text('SB-261209-099'), findsOneWidget);
      expect(find.text('Ready to claim'), findsWidgets);
      expect(find.text('Pickup Deadline'), findsOneWidget);

      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Claim'));
      await tester.tap(find.widgetWithText(FilledButton, 'Claim'));
      await tester.pumpAndSettle();

      expect(find.text('Claim Success'), findsOneWidget);
      await tester.tap(find.text('Check History'));
      await tester.pumpAndSettle();

      // 3. On History tab, Order Details is NOT shown inline; tapping a history item opens a pop-out dialog.
      expect(find.text('Orders History'), findsOneWidget);
      expect(find.text('Order Details: SBQR-DONE88'), findsNothing);

      await tester.tap(find.text('Croissant Selesai (2)'));
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('Order Details: SBQR-DONE88'), findsOneWidget);
      expect(find.text('SB-261209-088'), findsOneWidget);
      expect(find.text('Budi'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Close'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('Order Details: SBQR-DONE88'), findsNothing);

      // 4. Switching bottom tab from AddProductPage (sub-page of MyProductsPage) clears back stack.
      await tester.pumpWidget(
        MaterialApp(key: UniqueKey(), home: const MyProductsPage()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('+ Add Product'));
      await tester.pumpAndSettle();
      expect(find.byType(AddProductPage), findsOneWidget);

      await tester.tap(find.text('Orders'));
      await tester.pumpAndSettle();
      expect(find.byType(MerchantOrdersPage), findsOneWidget);
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      expect(navigator.canPop(), isFalse);
    },
  );

  testWidgets(
    'All roles (Consumer, Merchant, Admin) can upload/edit profile photo and sync Profile + Home avatars',
    (tester) async {
      final pngBytes = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
      );
      final fakePicker = _FakeFilePicker();
      FilePicker.platform = fakePicker;

      // 1. Consumer uploads profile photo -> Consumer Profile & Homepage Header avatar update live.
      mockUsername = 'AyuConsumer';
      mockRole = 'consumer';
      await AuthService.instance.login(
        username: 'AyuConsumer',
        password: 'password123',
      );
      fakePicker.onPickFiles = (type) async => FilePickerResult([
        PlatformFile(
          name: 'ayu_avatar.png',
          size: pngBytes.length,
          bytes: pngBytes,
        ),
      ]);

      await tester.pumpWidget(
        MaterialApp(key: UniqueKey(), home: const ConsumerProfilePage()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Upload photo'));
      await tester.pumpAndSettle();
      expect(find.text('ayu_avatar.png'), findsOneWidget);

      await tester.ensureVisible(find.text('Save profile'));
      await tester.tap(find.text('Save profile'));
      await tester.pumpAndSettle();

      expect(lastProfileUploadWasMultipart, isTrue);
      expect(
        AuthService.instance.currentUser?.profilePhotoUrl,
        endsWith('/media/profile_photos/ayu_avatar.png'),
      );
      final consumerProfileAvatar = tester.widget<UserProfileAvatar>(
        find.byType(UserProfileAvatar),
      );
      expect(
        consumerProfileAvatar.photoUrl,
        endsWith('/media/profile_photos/ayu_avatar.png'),
      );

      // Consumer Home header reflects the same live photoUrl automatically.
      final searchCtrl = TextEditingController();
      addTearDown(searchCtrl.dispose);
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: Scaffold(
            body: MerchantLocationHeader(
              searchController: searchCtrl,
              onSearchChanged: (_) {},
              onClearSearch: () {},
              locationLabel: 'Depok',
              onMenuTap: () {},
              onLocationTap: () {},
              onCartTap: () {},
            ),
          ),
        ),
      );
      final homeConsumerAvatar = tester.widget<UserProfileAvatar>(
        find.byType(UserProfileAvatar),
      );
      expect(
        homeConsumerAvatar.photoUrl,
        endsWith('/media/profile_photos/ayu_avatar.png'),
      );

      // 2. Merchant uploads photo -> Merchant Home avatar updates live.
      mockUsername = 'RotiMerchant';
      mockRole = 'merchant';
      mockProfilePhotoUrl = '';
      await AuthService.instance.login(
        username: 'RotiMerchant',
        password: 'password123',
      );
      fakePicker.onPickFiles = (type) async => FilePickerResult([
        PlatformFile(
          name: 'roti_logo.heic',
          size: pngBytes.length,
          bytes: pngBytes,
        ),
      ]);

      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: const ConsumerProfilePage(isMerchant: true),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Upload photo'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save profile'));
      await tester.tap(find.text('Save profile'));
      await tester.pumpAndSettle();

      expect(
        AuthService.instance.currentUser?.profilePhotoUrl,
        endsWith('/media/profile_photos/roti_logo.heic'),
      );

      await tester.pumpWidget(
        MaterialApp(key: UniqueKey(), home: const HomeMerchantPage()),
      );
      await tester.pump();
      final merchantHomeAvatar = tester.widget<UserProfileAvatar>(
        find.byType(UserProfileAvatar),
      );
      expect(
        merchantHomeAvatar.photoUrl,
        endsWith('/media/profile_photos/roti_logo.heic'),
      );

      // 3. Admin opens Admin profile from SimulatorBayarPage avatar & uploads photo.
      mockUsername = 'SuperAdmin';
      mockRole = 'admin';
      mockProfilePhotoUrl = '';
      await AuthService.instance.login(
        username: 'SuperAdmin',
        password: 'password123',
      );
      fakePicker.onPickFiles = (type) async => FilePickerResult([
        PlatformFile(
          name: 'admin_pic.png',
          size: pngBytes.length,
          bytes: pngBytes,
        ),
      ]);

      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: const SimulatorBayarPage(preview: false),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Open admin profile'));
      await tester.pumpAndSettle();
      expect(find.text('Admin profile'), findsOneWidget);

      await tester.tap(find.text('Edit profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Upload photo'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save profile'));
      await tester.tap(find.text('Save profile'));
      await tester.pumpAndSettle();

      expect(
        AuthService.instance.currentUser?.profilePhotoUrl,
        endsWith('/media/profile_photos/admin_pic.png'),
      );
      final adminProfileAvatar = tester.widget<UserProfileAvatar>(
        find.byType(UserProfileAvatar),
      );
      expect(
        adminProfileAvatar.photoUrl,
        endsWith('/media/profile_photos/admin_pic.png'),
      );
    },
  );

  testWidgets(
    'Bottom tab navigation slides horizontally in both directions (left->right and right->left)',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          onGenerateRoute: (_) => buildInitialTabRoute(
            page: const Scaffold(
              key: ValueKey('tab-0'),
              body: Center(child: Text('Tab 0')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final navigator = tester.state<NavigatorState>(find.byType(Navigator));

      // 1. Move left -> right (0 -> 2): old page exits LEFT (dx < 0), new page enters from RIGHT (dx > 0).
      navigator.pushReplacement(
        buildBottomTabSlideRoute(
          page: const Scaffold(
            key: ValueKey('tab-2'),
            body: Center(child: Text('Tab 2')),
          ),
          fromIndex: 0,
          toIndex: 2,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final tab0ExitDx = tester
          .getTopLeft(find.byKey(const ValueKey('tab-0')))
          .dx;
      final tab2EnterDx = tester
          .getTopLeft(find.byKey(const ValueKey('tab-2')))
          .dx;
      expect(tab0ExitDx, lessThan(0));
      expect(tab2EnterDx, greaterThan(0));
      await tester.pumpAndSettle();

      // 2. Move right -> left (2 -> 1): old page exits RIGHT (dx > 0), new page enters from LEFT (dx < 0).
      navigator.pushReplacement(
        buildBottomTabSlideRoute(
          page: const Scaffold(
            key: ValueKey('tab-1'),
            body: Center(child: Text('Tab 1')),
          ),
          fromIndex: 2,
          toIndex: 1,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final tab2ExitDx = tester
          .getTopLeft(find.byKey(const ValueKey('tab-2')))
          .dx;
      final tab1EnterDx = tester
          .getTopLeft(find.byKey(const ValueKey('tab-1')))
          .dx;
      expect(tab2ExitDx, greaterThan(0));
      expect(tab1EnterDx, lessThan(0));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('tab-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('tab-2')), findsNothing);
    },
  );

  testWidgets(
    'Consumer & Merchant shells keep top bar and bottom navbar fixed while sliding only body left/right',
    (tester) async {
      // 1. Consumer shell: Home (0) -> Profile (3) -> Catalog (1)
      mockUsername = 'BurhanConsumer';
      mockRole = 'consumer';
      await AuthService.instance.login(
        username: 'BurhanConsumer',
        password: 'password123',
      );

      final shellMapClient = MockClient((request) async {
        if (request.url.path == Uri.parse(ApiEndpoints.landing).path) {
          return http.Response(
            jsonEncode({
              'daily_deals': [],
              'nearby_merchants': [],
              'environment_stats': {
                'available_packages': 2,
                'active_merchants': 4,
                'new_merchants': 1,
                'max_discount_percent': 50,
                'estimated_co2_saved_kg': 5.0,
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response(
          '[]',
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      final fakeMapRepo = MerchantLocationRepository(
        apiService: MerchantLocationApiService(client: shellMapClient),
      );
      final consumerMapController = MerchantLocationController(
        repository: fakeMapRepo,
      );
      addTearDown(consumerMapController.dispose);

      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: HomeConsumerPage(mapController: consumerMapController),
        ),
      );
      await tester.pumpAndSettle();

      // Switch left -> right: Home (0) -> Profile (3)
      await tester.tap(find.text('Profile'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('consumer-shell-top-bar')))
            .dx,
        0.0,
      );
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('consumer-shell-bottom-nav')))
            .dx,
        0.0,
      );
      expect(tester.getTopLeft(find.byType(MerchantMapPage)).dx, lessThan(0.0));
      expect(
        tester.getTopLeft(find.byType(ConsumerProfilePage)).dx,
        greaterThan(0.0),
      );
      await tester.pumpAndSettle();

      // Switch right -> left: Profile (3) -> Orders (2)
      await tester.tap(find.text('Orders'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('consumer-shell-top-bar')))
            .dx,
        0.0,
      );
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('consumer-shell-bottom-nav')))
            .dx,
        0.0,
      );
      expect(
        tester.getTopLeft(find.byType(ConsumerProfilePage)).dx,
        greaterThan(0.0),
      );
      expect(tester.getTopLeft(find.byType(MyOrdersPage)).dx, lessThan(0.0));
      await tester.pumpAndSettle();

      // 2. Merchant shell: Home (0) -> Products (1) -> Home (0)
      mockUsername = 'CasaPasta';
      mockRole = 'merchant';
      await AuthService.instance.login(
        username: 'CasaPasta',
        password: 'password123',
      );
      final merchantMapController = MerchantLocationController(
        repository: fakeMapRepo,
      );
      addTearDown(merchantMapController.dispose);

      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: HomeMerchantPage(controller: merchantMapController),
        ),
      );
      await tester.pumpAndSettle();

      // Switch left -> right: Home (0) -> Products (1)
      await tester.tap(find.text('Products'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('merchant-shell-top-bar')))
            .dx,
        0.0,
      );
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('merchant-shell-bottom-nav')))
            .dx,
        0.0,
      );
      expect(
        tester.getTopLeft(find.byType(MyProductsPage)).dx,
        greaterThan(0.0),
      );
      await tester.pumpAndSettle();

      // Switch right -> left: Products (1) -> Home (0)
      await tester.tap(find.text('Home'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('merchant-shell-top-bar')))
            .dx,
        0.0,
      );
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('merchant-shell-bottom-nav')))
            .dx,
        0.0,
      );
      expect(
        tester.getTopLeft(find.byType(MyProductsPage)).dx,
        greaterThan(0.0),
      );
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'QR upload on SimulatorBayarPage and MerchantOrdersPage uses FileType.custom without compression',
    (tester) async {
      final pngBytes = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
      );
      FileType? capturedType;
      bool? capturedCompression;
      List<String>? capturedExtensions;
      final fakePicker = _FakeFilePicker()
        ..onPickFilesFull = (type, allowedExtensions, allowCompression) async {
          capturedType = type;
          capturedExtensions = allowedExtensions;
          capturedCompression = allowCompression;
          return FilePickerResult([
            PlatformFile(
              name: 'SisaBayarQR.png',
              size: pngBytes.length,
              bytes: pngBytes,
            ),
          ]);
        };
      FilePicker.platform = fakePicker;

      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: const SimulatorBayarPage(preview: false),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Upload payment proof'));
      await tester.pumpAndSettle();

      expect(capturedType, FileType.custom);
      expect(capturedCompression, isFalse);
      expect(capturedExtensions, containsAll(['png', 'jpg', 'jpeg', 'webp']));

      capturedType = null;
      capturedCompression = null;
      capturedExtensions = null;

      await tester.pumpWidget(
        MaterialApp(key: UniqueKey(), home: const MerchantOrdersPage()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Upload QR Claim'));
      await tester.pumpAndSettle();

      expect(capturedType, FileType.custom);
      expect(capturedCompression, isFalse);
      expect(capturedExtensions, containsAll(['png', 'jpg', 'jpeg', 'webp']));
    },
  );

  testWidgets(
    'QrScannerPage shows actionable error with retry and reactive flash controls',
    (tester) async {
      final controller = _FakeMobileScannerController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: QrScannerPage(
            title: 'Scan SisaBayarQR',
            subtitle: "Point the camera at the customer's SisaBayarQR code.",
            controller: controller,
          ),
        ),
      );
      await tester.pump();

      // 1. Permission denied surfaces a clear message + Try again button, and disables flash.
      controller.emitPermissionDenied();
      await tester.pump();

      expect(find.text('Unable to start camera'), findsOneWidget);
      expect(
        find.textContaining('Camera permission was denied'),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Camera unavailable'), findsOneWidget);

      // 2. Retry starts the camera and enables reactive Flash Off -> Flash On toggling.
      await tester.tap(find.text('Try again'));
      await tester.pump();

      expect(controller.startCalls, 1);
      expect(find.text('Flash Off'), findsOneWidget);

      await tester.tap(find.byTooltip('Turn flash on'));
      await tester.pump();

      expect(controller.toggleTorchCalls, 1);
      expect(find.text('Flash On'), findsOneWidget);
      expect(find.byTooltip('Turn flash off'), findsOneWidget);
    },
  );

  testWidgets(
    'MerchantLocationController auto-detects GPS location and LocationPickerSheet exposes GPS action',
    (tester) async {
      final mockClient = MockClient((request) async {
        if (request.url.host == 'nominatim.openstreetmap.org' &&
            request.url.path == '/reverse') {
          return http.Response(
            jsonEncode({
              'address': {'suburb': 'Tebet', 'city': 'Jakarta Selatan'},
            }),
            200,
          );
        }
        return http.Response(jsonEncode([]), 200);
      });

      final fakeGps = _FakeDeviceLocationService(
        const DeviceLocationResult(
          status: DeviceLocationStatus.success,
          coordinates: LatLng(-6.2297, 106.8562),
        ),
      );
      final repo = MerchantLocationRepository(
        apiService: MerchantLocationApiService(client: mockClient),
        mapsApiService: OsmMapsApiService(client: mockClient),
      );
      final controller = MerchantLocationController(
        repository: repo,
        locationService: fakeGps,
      );
      addTearDown(controller.dispose);

      await controller.initialize();
      await tester.pumpAndSettle();

      expect(fakeGps.calls, 1);
      expect(controller.selectedArea.id, 'gps-current');
      expect(controller.selectedArea.label, 'Tebet, Jakarta Selatan');
      expect(controller.selectedArea.latitude, closeTo(-6.2297, 0.0001));
      expect(controller.selectedArea.longitude, closeTo(106.8562, 0.0001));

      var pickerTriggeredGps = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LocationPickerSheet(
              currentArea: controller.selectedArea,
              presetAreas: controller.presetAreas,
              onSearchAreas: controller.searchAreas,
              onUseCurrentLocation: () async {
                pickerTriggeredGps = true;
                await controller.useCurrentLocation();
                return controller.selectedArea;
              },
            ),
          ),
        ),
      );

      expect(find.text('Use my current location'), findsOneWidget);
      await tester.tap(find.text('Use my current location'));
      await tester.pumpAndSettle();
      expect(pickerTriggeredGps, isTrue);
      expect(fakeGps.calls, 2);
    },
  );
}

class _FakeDeviceLocationService implements IDeviceLocationService {
  final DeviceLocationResult result;
  int calls = 0;

  _FakeDeviceLocationService(this.result);

  @override
  Future<DeviceLocationResult> getCurrentLocation() async {
    calls++;
    return result;
  }

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;
}

class _FakeMobileScannerController extends MobileScannerController {
  _FakeMobileScannerController() : super(autoStart: false);

  int startCalls = 0;
  int toggleTorchCalls = 0;

  void emitPermissionDenied() {
    value = const MobileScannerState(
      availableCameras: 1,
      cameraDirection: CameraFacing.back,
      cameraLensType: CameraLensType.any,
      isInitialized: true,
      isStarting: false,
      isRunning: false,
      size: Size.zero,
      torchState: TorchState.unavailable,
      zoomScale: 1,
      deviceOrientation: DeviceOrientation.portraitUp,
      error: MobileScannerException(
        errorCode: MobileScannerErrorCode.permissionDenied,
      ),
    );
  }

  @override
  Future<void> start({
    CameraFacing? cameraDirection,
    CameraLensType? cameraLensType,
  }) async {
    startCalls++;
    value = const MobileScannerState(
      availableCameras: 1,
      cameraDirection: CameraFacing.back,
      cameraLensType: CameraLensType.any,
      isInitialized: true,
      isStarting: false,
      isRunning: true,
      size: Size(640, 480),
      torchState: TorchState.off,
      zoomScale: 1,
      deviceOrientation: DeviceOrientation.portraitUp,
    );
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> toggleTorch() async {
    toggleTorchCalls++;
    value = value.copyWith(
      torchState: value.torchState == TorchState.on
          ? TorchState.off
          : TorchState.on,
    );
  }

  @override
  Widget buildCameraView() => const SizedBox.expand();

  @override
  // ignore: must_call_super
  Future<void> dispose() async {
    // Skip platform channel cleanup in unit tests.
  }
}

class _FakeFilePicker extends FilePicker {
  Future<String?> Function()? onSaveFile;
  Future<FilePickerResult?> Function(FileType type)? onPickFiles;
  Future<FilePickerResult?> Function(
    FileType type,
    List<String>? allowedExtensions,
    bool allowCompression,
  )?
  onPickFilesFull;

  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = true,
    int compressionQuality = 30,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async {
    if (onPickFilesFull != null) {
      return onPickFilesFull!(type, allowedExtensions, allowCompression);
    }
    return onPickFiles?.call(type);
  }

  @override
  Future<String?> saveFile({
    String? dialogTitle,
    String? fileName,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Uint8List? bytes,
    bool lockParentWindow = false,
  }) async {
    return onSaveFile?.call();
  }
}
