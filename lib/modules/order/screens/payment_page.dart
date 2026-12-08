import 'package:flutter/material.dart';

import '../../catalog/widgets/product_card.dart';
import '../models/cart_draft.dart';
import '../models/order_preview.dart';
import '../widgets/order_widgets.dart';
import 'cart_checkout_page.dart';
import 'my_orders_page.dart';
import 'simulator_bayar_page.dart';

class PaymentPage extends StatelessWidget {
  final List<CartItem> items;
  final bool preview;

  const PaymentPage({
    super.key,
    this.items = const [],
    this.preview = OrderPreview.enabled,
  });

  @override
  Widget build(BuildContext context) {
    final displayItems = preview && items.isEmpty
        ? OrderPreview.items()
        : items;
    final total = displayItems.fold<int>(0, (sum, item) => sum + item.total);
    return OrderScaffold(
      backLabel: 'Back',
      onBack: () => orderGoBack(context, CartCheckoutPage(preview: preview)),
      body: OrderBody(
        children: [
          OrderPageHeading(
            'Payment',
            preview
                ? 'Pay within 15 minutes to\nsecure your order.'
                : 'One payment for all items in a single checkout.',
          ),
          if (preview) ...[
            const _PaymentStatus(),
            const SizedBox(height: 12),
            _PaymentQrCard(total: total),
            const SizedBox(height: 12),
            const _PaymentInstructions(),
            const SizedBox(height: 14),
            OrderButton(
              'Upload payment proof',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      SimulatorBayarPage(preview: true, items: displayItems),
                ),
              ),
              trailingIcon: Icons.chevron_right,
            ),
          ] else ...[
            const OrderNotice(
              'This is a pre-checkout summary. No transaction or payment QR has been created.',
            ),
            const SizedBox(height: 12),
            OrderPanel(
              title: 'Order details',
              children: [
                if (displayItems.isEmpty)
                  const OrderText(
                    'No items selected yet.',
                    color: OrderColors.muted,
                  ),
                for (final item in displayItems) ...[
                  OrderDetailRow(
                    '${item.product.productName} × ${item.quantity}',
                    formatRupiah(item.total),
                  ),
                  OrderText(
                    item.product.merchantName,
                    size: 12,
                    color: OrderColors.muted,
                  ),
                  const OrderDivider(height: 18),
                ],
                OrderText(
                  'Total ${formatRupiah(total)}',
                  size: 24,
                  bold: true,
                  color: OrderColors.dark,
                ),
              ],
            ),
            const SizedBox(height: 12),
            const OrderPanel(
              title: 'SisaBayarQR',
              children: [
                OrderEmptyState(
                  icon: Icons.qr_code_2,
                  title: 'No payment QR yet',
                  message: 'The QR and payment deadline will appear once the order is created.',
                  minHeight: 180,
                ),
                OrderButton('Place order', onPressed: null),
                SizedBox(height: 10),
                OrderText(
                  'Checkout and payment are not available yet.',
                  align: TextAlign.center,
                  color: OrderColors.muted,
                  size: 12,
                ),
              ],
            ),
            const SizedBox(height: 12),
            const _PaymentInstructions(),
            const SizedBox(height: 14),
            OrderButton(
              'Back to cart',
              outline: true,
              onPressed: () =>
                  orderGoBack(context, CartCheckoutPage(preview: preview)),
            ),
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MyOrdersPage(preview: preview),
                ),
              ),
              child: const Text('View my orders'),
            ),
          ],
        ],
      ),
    );
  }
}

class _PaymentStatus extends StatelessWidget {
  const _PaymentStatus();

  @override
  Widget build(BuildContext context) => OrderPanel(
    gradient: OrderColors.gentle,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    children: [
      Row(
        children: [
          const OrderRoundIcon(Icons.schedule, background: OrderColors.white),
          const SizedBox(width: 9),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                OrderText(
                  'Awaiting payment',
                  size: 13,
                  bold: true,
                  color: OrderColors.dark,
                  height: 1.2,
                ),
                SizedBox(height: 3),
                OrderText(
                  'Pay before the time runs out.',
                  size: 10.5,
                  color: OrderColors.primary,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              OrderText(
                '14:56',
                size: 24,
                bold: true,
                color: OrderColors.dark,
                height: 1.15,
              ),
              OrderText(
                'Sample time',
                size: 10.5,
                color: OrderColors.primary,
                height: 1.2,
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

class _PaymentQrCard extends StatelessWidget {
  final int total;
  const _PaymentQrCard({required this.total});

  @override
  Widget build(BuildContext context) => OrderPanel(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
    children: [
      const OrderText(
        'SisaBayarQR',
        size: 21,
        bold: true,
        color: OrderColors.dark,
        align: TextAlign.center,
        height: 1.15,
      ),
      const SizedBox(height: 6),
      Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: Image.asset(
            OrderPreview.paymentQrAsset,
            width: 170,
            height: 170,
            filterQuality: FilterQuality.none,
            semanticLabel: 'Sample QR for design preview',
          ),
        ),
      ),
      const SizedBox(height: 6),
      const Wrap(
        alignment: WrapAlignment.center,
        spacing: 6,
        children: [
          OrderText(
            'Payment QR ID',
            size: 10.5,
            color: OrderColors.muted,
            height: 1.2,
          ),
          OrderText(
            'Sample QR · not for payment',
            size: 10,
            color: OrderColors.muted,
            height: 1.2,
          ),
        ],
      ),
      const SizedBox(height: 2),
      const OrderText(
        OrderPreview.paymentReference,
        size: 14,
        bold: true,
        align: TextAlign.center,
        height: 1.15,
      ),
      const OrderDivider(height: 12),
      Row(
        children: [
          const Expanded(
            child: OrderText('Total payment', size: 13.5, bold: true),
          ),
          Expanded(
            child: OrderText(
              formatRupiah(total),
              size: 24,
              bold: true,
              color: OrderColors.dark,
              align: TextAlign.end,
              height: 1.15,
            ),
          ),
        ],
      ),
      const SizedBox(height: 6),
      const OrderButton(
        'Download SisaBayarQR',
        outline: true,
        onPressed: null,
        minHeight: 34,
        fontSize: 12.5,
      ),
    ],
  );
}

class _PaymentInstructions extends StatelessWidget {
  const _PaymentInstructions();

  @override
  Widget build(BuildContext context) {
    const steps = [
      'Pay using SisaBayarQR.',
      'Prepare a photo of your payment proof.',
      'Upload proof to the simulator, then confirm.',
    ];
    return OrderPanel(
      title: 'How to pay',
      color: OrderColors.soft,
      outlined: true,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      titleSpacing: 8,
      children: [
        for (int i = 0; i < steps.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == steps.length - 1 ? 0 : 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 21,
                  height: 21,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: OrderColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: OrderText(
                    '${i + 1}',
                    size: 12,
                    bold: true,
                    color: OrderColors.white,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(child: OrderText(steps[i], size: 12)),
              ],
            ),
          ),
      ],
    );
  }
}
