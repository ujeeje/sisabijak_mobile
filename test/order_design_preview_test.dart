import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sisabijak_mobile/modules/order/models/cart_draft.dart';
import 'package:sisabijak_mobile/modules/order/models/order_preview.dart';
import 'package:sisabijak_mobile/modules/order/screens/cart_checkout_page.dart';
import 'package:sisabijak_mobile/modules/order/screens/merchant_orders_page.dart';
import 'package:sisabijak_mobile/modules/order/screens/my_orders_page.dart';
import 'package:sisabijak_mobile/modules/order/screens/payment_page.dart';
import 'package:sisabijak_mobile/modules/order/screens/qr_validator_page.dart';
import 'package:sisabijak_mobile/modules/order/screens/simulator_bayar_page.dart';
import 'package:sisabijak_mobile/common/widgets/consumer_bottom_nav.dart';

void main() {
  testWidgets(
    'Preview checkout uses its own cart and leads to the illustrated payment and simulator',
    (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final realItems = CartDraft.instance.items;
      await tester.pumpWidget(
        const MaterialApp(home: CartCheckoutPage(preview: true)),
      );
      expect(find.text('Mystery Bread Box'), findsOneWidget);
      expect(find.text('Rp15.000'), findsWidgets);
      await tester.tap(find.byTooltip('Increase Mystery Bread Box'));
      await tester.pumpAndSettle();
      expect(find.text('Rp30.000'), findsWidgets);
      await tester.ensureVisible(find.text('Pay now'));
      await tester.tap(find.text('Pay now'));
      await tester.pumpAndSettle();
      expect(find.text('Sample QR · not for payment'), findsOneWidget);
      expect(find.text('Rp30.000'), findsOneWidget);
      final download = find.widgetWithText(
        OutlinedButton,
        'Download SisaBayarQR',
      );
      expect(tester.widget<OutlinedButton>(download).onPressed, isNull);
      await tester.ensureVisible(find.text('Upload payment proof'));
      await tester.tap(find.text('Upload payment proof'));
      await tester.pumpAndSettle();
      expect(find.text('Payment Simulator'), findsOneWidget);
      expect(find.text('Rp30.000'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Upload payment proof'),
            )
            .onPressed,
        isNull,
      );
      expect(CartDraft.instance.items, realItems);
    },
  );

  testWidgets(
    'Preview roles show the Figma example order with claim confirmation still disabled',
    (tester) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MaterialApp(home: MyOrdersPage(preview: true)),
      );
      expect(find.text(OrderPreview.consumerId), findsOneWidget);
      expect(find.text('Active (1)'), findsOneWidget);
      expect(find.text('My Orders'), findsOneWidget);
      expect(find.byType(ConsumerBottomNav), findsOneWidget);
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(find.text('Order History'), findsOneWidget);
      expect(find.text('No orders yet'), findsOneWidget);
      expect(find.text('Start shopping'), findsOneWidget);
      await tester.pumpWidget(
        const MaterialApp(home: MerchantOrdersPage(preview: true)),
      );
      await tester.pumpAndSettle();
      expect(find.text(OrderPreview.merchantId), findsNWidgets(2));
      expect(find.text('Ready for pickup'), findsNWidgets(2));
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Withdraw'))
            .onPressed,
        isNull,
      );
      await tester.tap(find.text('Enter claim code'));
      await tester.pumpAndSettle();
      expect(find.text('Awaiting claim code'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), 'SBQR-EXAMPLE');
      await tester.tap(find.text('Check code'));
      await tester.pumpAndSettle();
      expect(find.text('SBQR-EXAMPLE'), findsWidgets);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Confirm claim'),
            )
            .onPressed,
        isNull,
      );
    },
  );

  testWidgets('All design preview screens fit at 320px wide', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final screen in <Widget>[
      const CartCheckoutPage(preview: true),
      const PaymentPage(preview: true),
      const SimulatorBayarPage(preview: true),
      const MyOrdersPage(preview: true),
      const MerchantOrdersPage(preview: true),
      const QrValidatorPage(preview: true),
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
