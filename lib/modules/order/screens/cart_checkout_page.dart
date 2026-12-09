import 'package:flutter/material.dart';

import '../../authentication/services/auth_service.dart';
import '../../catalog/models/product.dart';
import '../../catalog/screens/catalog_page.dart';
import '../../catalog/widgets/product_card.dart';
import '../../landing/screens/home_consumer_page.dart';
import '../models/cart_draft.dart';
import '../models/order_preview.dart';
import '../services/order_service.dart';
import '../widgets/order_widgets.dart';
import 'my_orders_page.dart';
import 'payment_page.dart';

class CartCheckoutPage extends StatefulWidget {
  final Product? initialProduct;
  final CartDraft? cart;
  final bool preview;

  const CartCheckoutPage({
    super.key,
    this.initialProduct,
    this.cart,
    this.preview = OrderPreview.enabled,
  });

  @override
  State<CartCheckoutPage> createState() => _CartCheckoutPageState();
}

class _CartCheckoutPageState extends State<CartCheckoutPage> {
  late final CartDraft cart;
  late final bool ownsCart;
  bool couldAdd = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    ownsCart = widget.preview && widget.cart == null;
    cart = widget.cart ?? (ownsCart ? CartDraft() : CartDraft.instance);
    final initial =
        widget.initialProduct ?? (ownsCart ? OrderPreview.product() : null);
    if (initial != null) {
      if (ownsCart) {
        couldAdd = cart.add(initial);
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          setState(() => couldAdd = cart.add(initial));
        });
      }
    }
  }

  @override
  void dispose() {
    if (ownsCart) cart.dispose();
    super.dispose();
  }

  Future<void> _handleCheckout() async {
    if (widget.preview) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PaymentPage(items: cart.items, preview: true),
        ),
      );
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      final items = List<CartItem>.from(cart.items);
      final data = await OrderService.instance.checkout(items);
      if (!mounted) return;
      for (final item in items) {
        cart.remove(item.product.productId);
      }
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => PaymentPage(
            items: items,
            orderId: data['order_id'] as int?,
            paymentData: data,
            preview: false,
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not process checkout.')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _openOrders() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MyOrdersPage(preview: widget.preview)),
    );
  }

  @override
  Widget build(BuildContext context) => OrderScaffold(
    onBack: () => orderGoBack(context, const HomeConsumerPage()),
    headerAction: widget.preview
        ? null
        : IconButton(
            tooltip: 'My Orders',
            icon: const Icon(
              Icons.receipt_long_outlined,
              color: OrderColors.dark,
              size: 21,
            ),
            onPressed: _openOrders,
          ),
    body: AnimatedBuilder(
      animation: cart,
      builder: (context, _) => OrderBody(
        children: [
          const OrderPageHeading(
            'Checkout',
            'Review your order before continuing\nto payment.',
          ),
          if (!couldAdd) ...[
            const OrderNotice(
              'Item not added: stock, quantity limit, or pickup time is unavailable.',
            ),
            const SizedBox(height: 12),
          ],
          if (cart.items.isEmpty)
            OrderPanel(
              color: OrderColors.soft,
              outlined: true,
              children: [
                OrderEmptyState(
                  icon: Icons.shopping_bag_outlined,
                  title: 'Your cart is empty',
                  message: 'Choose food from the catalog to start saving surplus food.',
                  action: OrderButton(
                    'Browse catalog',
                    icon: Icons.storefront_outlined,
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const CatalogPage()),
                    ),
                  ),
                ),
              ],
            )
          else ...[
            for (final item in cart.items) ...[
              _CartItemCard(
                item: item,
                canIncrease: item.quantity < cart.limit(item.product),
                onIncrease: () =>
                    cart.setQuantity(item.product.productId, item.quantity + 1),
                onDecrease: item.quantity > 1
                    ? () => cart.setQuantity(
                        item.product.productId,
                        item.quantity - 1,
                      )
                    : null,
                onRemove: () => cart.remove(item.product.productId),
              ),
              const SizedBox(height: 12),
              _PickupCard(item: item, preview: widget.preview),
              const SizedBox(height: 12),
            ],
            _CheckoutSummary(cart: cart),
            const SizedBox(height: 14),
            OrderButton(
              _isSubmitting ? 'Processing...' : 'Pay now',
              fontSize: 15,
              onPressed: _isSubmitting ? null : _handleCheckout,
            ),
            const SizedBox(height: 10),
            OrderText(
              widget.preview ? 'Design preview · sample data.' : 'Cart saved temporarily. Your order has not been sent to the store.',
              align: TextAlign.center,
              size: 11,
              color: OrderColors.muted,
            ),
          ],
        ],
      ),
    ),
  );
}

class _CartItemCard extends StatelessWidget {
  final CartItem item;
  final bool canIncrease;
  final VoidCallback onIncrease;
  final VoidCallback? onDecrease;
  final VoidCallback onRemove;

  const _CartItemCard({
    required this.item,
    required this.canIncrease,
    required this.onIncrease,
    required this.onDecrease,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final product = item.product;
    return OrderPanel(
      title: 'Order items',
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 11),
      titleSpacing: 8,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OrderProductPhoto(url: product.photoUrl),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  OrderText(
                    product.merchantName,
                    size: 12,
                    color: OrderColors.muted,
                    height: 1.2,
                  ),
                  const SizedBox(height: 2),
                  OrderText(
                    product.productName,
                    size: 16,
                    bold: true,
                    height: 1.15,
                  ),
                  if (product.discountRate > 0) ...[
                    const SizedBox(height: 4),
                    OrderBadge('Save ${product.discountRate.round()}%'),
                  ],
                  const SizedBox(height: 3),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OrderText(
                        formatRupiah(item.total),
                        size: 19,
                        bold: true,
                        color: OrderColors.dark,
                        height: 1.15,
                      ),
                      if (product.realPrice > product.discountPrice)
                        OrderText(
                          formatRupiah(product.realPrice * item.quantity),
                          size: 12,
                          color: OrderColors.faint,
                          decoration: TextDecoration.lineThrough,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const OrderDivider(height: 18),
        Row(
          children: [
            const Expanded(
              child: OrderText(
                'Quantity',
                size: 13,
                bold: true,
                color: OrderColors.dark,
              ),
            ),
            IconButton(
              tooltip: 'Remove',
              onPressed: onRemove,
              icon: const Icon(
                Icons.delete_outline,
                color: OrderColors.muted,
                size: 19,
              ),
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints.tightFor(width: 38, height: 34),
              padding: EdgeInsets.zero,
            ),
            _QuantityControl(
              name: product.productName,
              quantity: item.quantity,
              onDecrease: onDecrease,
              onIncrease: canIncrease ? onIncrease : null,
            ),
          ],
        ),
      ],
    );
  }
}

class _QuantityControl extends StatelessWidget {
  final String name;
  final int quantity;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  const _QuantityControl({
    required this.name,
    required this.quantity,
    required this.onDecrease,
    required this.onIncrease,
  });

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: OrderColors.white,
      border: Border.all(color: const Color(0xFFB5C5B2)),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Decrease $name',
          icon: const Icon(Icons.remove, size: 18),
          onPressed: onDecrease,
          color: OrderColors.dark,
          disabledColor: OrderColors.faint,
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 38, height: 34),
        ),
        SizedBox(
          width: 26,
          child: OrderText(
            '$quantity',
            size: 15,
            bold: true,
            align: TextAlign.center,
          ),
        ),
        IconButton(
          tooltip: 'Increase $name',
          icon: const Icon(Icons.add, size: 18),
          onPressed: onIncrease,
          color: OrderColors.dark,
          disabledColor: OrderColors.faint,
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 38, height: 34),
        ),
      ],
    ),
  );
}

class _PickupCard extends StatelessWidget {
  final CartItem item;
  final bool preview;
  const _PickupCard({required this.item, required this.preview});

  @override
  Widget build(BuildContext context) {
    final start = item.product.startPickup.toLocal();
    final end = item.product.endPickup.toLocal();
    return OrderPanel(
      color: OrderColors.soft,
      outlined: true,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      children: [
        OrderMeta(
          icon: Icons.schedule,
          label: 'Estimated pickup',
          value: '${formatJam(start)} – ${formatJam(end)}',
          note: preview
              ? 'Estimated from checkout time'
              : '${start.day}/${start.month} · Product pickup schedule',
        ),
        const OrderDivider(height: 16),
        OrderMeta(
          icon: Icons.location_on_outlined,
          label: 'Store location',
          value: item.product.address.isEmpty
              ? 'Address unavailable'
              : item.product.address,
        ),
      ],
    );
  }
}

class _CheckoutSummary extends StatelessWidget {
  final CartDraft cart;
  const _CheckoutSummary({required this.cart});

  @override
  Widget build(BuildContext context) {
    final savings = (cart.originalTotal - cart.total).clamp(0, double.infinity);
    return OrderPanel(
      title: 'Order summary',
      titleSpacing: 8,
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 14),
      children: [
        OrderDetailRow('Subtotal', formatRupiah(cart.total)),
        const SizedBox(height: 6),
        const OrderDetailRow('Service fee', 'Rp0'),
        const OrderDivider(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Expanded(
              child: OrderText('Total payment', size: 13.5, bold: true),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OrderText(
                formatRupiah(cart.total),
                size: 24,
                bold: true,
                color: OrderColors.dark,
                align: TextAlign.end,
                height: 1.15,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            gradient: OrderColors.gentle,
            borderRadius: BorderRadius.circular(11),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Row(
            children: [
              const Icon(Icons.check, size: 21, color: OrderColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    OrderText(
                      'You save ${formatRupiah(savings)}',
                      size: 12.5,
                      bold: true,
                      color: OrderColors.dark,
                      height: 1.16,
                    ),
                    OrderText(
                      'from the regular price of ${formatRupiah(cart.originalTotal)}',
                      size: 11,
                      color: OrderColors.primary,
                      height: 1.2,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
