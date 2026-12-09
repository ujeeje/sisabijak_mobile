import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import '../../authentication/widgets/auth_ui_components.dart';
import '../../catalog/models/product.dart';
import '../../catalog/screens/catalog_page.dart';
import '../../catalog/widgets/product_card.dart';
import '../../landing/screens/home_consumer_page.dart';
import '../models/cart_draft.dart';
import '../models/order_preview.dart';
import '../widgets/order_widgets.dart';
import 'cart_checkout_page.dart';

/// Halaman Keranjang (Cart) terpisah untuk role Consumer sesuai desain Figma
/// `Cart Page` sebelum masuk ke halaman `Checkout` (`CartCheckoutPage`).
class CartPage extends StatefulWidget {
  final Product? initialProduct;
  final CartDraft? cart;
  final bool preview;

  const CartPage({
    super.key,
    this.initialProduct,
    this.cart,
    this.preview = OrderPreview.enabled,
  });

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  late final CartDraft _cart;
  late final bool _ownsCart;
  bool _couldAdd = true;

  @override
  void initState() {
    super.initState();
    _ownsCart = widget.preview && widget.cart == null;
    _cart = widget.cart ?? (_ownsCart ? CartDraft() : CartDraft.instance);
    final initial =
        widget.initialProduct ?? (_ownsCart ? OrderPreview.product() : null);
    if (initial != null) {
      if (_ownsCart) {
        _couldAdd = _cart.add(initial);
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          setState(() => _couldAdd = _cart.add(initial));
        });
      }
    }
  }

  @override
  void dispose() {
    if (_ownsCart) _cart.dispose();
    super.dispose();
  }

  int get _totalItemCount =>
      _cart.items.fold<int>(0, (sum, item) => sum + item.quantity);

  void _openCheckout() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CartCheckoutPage(
          cart: _cart,
          preview: widget.preview,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _cart,
      builder: (context, _) {
        final items = _cart.items;
        final totalCount = _totalItemCount;
        final savings = (_cart.originalTotal - _cart.total)
            .clamp(0, double.infinity);

        return OrderScaffold(
          backLabel: 'Back',
          onBack: () => orderGoBack(context, const HomeConsumerPage()),
          topBar: AuthTopBar(
            backLabel: '← Back',
            onBackPressed: () =>
                orderGoBack(context, const HomeConsumerPage()),
          ),
          body: OrderBody(
            children: [
              const OrderPageHeading(
                'Cart',
                'Your favorites, for less.',
              ),
              if (!_couldAdd) ...[
                const OrderNotice(
                  'Item not added: stock, quantity limit, or pickup time is unavailable.',
                ),
                const SizedBox(height: 12),
              ],
              if (items.isEmpty)
                OrderPanel(
                  color: OrderColors.soft,
                  outlined: true,
                  children: [
                    OrderEmptyState(
                      icon: Icons.shopping_bag_outlined,
                      title: 'Your cart is empty',
                      message:
                          'Choose food from the catalog to start saving surplus food.',
                      action: OrderButton(
                        'Browse catalog',
                        icon: Icons.storefront_outlined,
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const CatalogPage(),
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              else ...[
                OrderText(
                  '$totalCount ${totalCount == 1 ? 'item' : 'items'} in your cart',
                  size: 13.5,
                  bold: true,
                  color: OrderColors.dark,
                ),
                const SizedBox(height: 12),
                for (final item in items) ...[
                  _CartListCard(
                    item: item,
                    canIncrease: item.quantity < _cart.limit(item.product),
                    onIncrease: () => _cart.setQuantity(
                      item.product.productId,
                      item.quantity + 1,
                    ),
                    onDecrease: item.quantity > 1
                        ? () => _cart.setQuantity(
                            item.product.productId,
                            item.quantity - 1,
                          )
                        : null,
                    onRemove: () => _cart.remove(item.product.productId),
                  ),
                  const SizedBox(height: 12),
                ],
                _CartOrderSummary(
                  originalTotal: _cart.originalTotal,
                  savings: savings,
                ),
              ],
            ],
          ),
          bottomNavigationBar: items.isEmpty
              ? null
              : _CartBottomCheckoutBar(
                  total: _cart.total,
                  savings: savings,
                  totalCount: totalCount,
                  onCheckout: _openCheckout,
                ),
        );
      },
    );
  }
}

class _CartListCard extends StatelessWidget {
  final CartItem item;
  final bool canIncrease;
  final VoidCallback onIncrease;
  final VoidCallback? onDecrease;
  final VoidCallback onRemove;

  const _CartListCard({
    required this.item,
    required this.canIncrease,
    required this.onIncrease,
    required this.onDecrease,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final product = item.product;
    final start = product.startPickup.toLocal();
    final end = product.endPickup.toLocal();
    final itemSavings =
        ((product.realPrice - product.discountPrice) * item.quantity)
            .clamp(0, double.infinity);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: OrderColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDCE6DD)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OrderProductPhoto(url: product.photoUrl, size: 78),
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
                      color: OrderColors.dark,
                      height: 1.2,
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        OrderText(
                          formatRupiah(product.discountPrice),
                          size: 17,
                          bold: true,
                          color: AppColors.secondary,
                          height: 1.15,
                        ),
                        if (product.realPrice > product.discountPrice)
                          OrderText(
                            formatRupiah(product.realPrice),
                            size: 12,
                            color: OrderColors.faint,
                            decoration: TextDecoration.lineThrough,
                          ),
                      ],
                    ),
                    if (product.discountRate > 0) ...[
                      const SizedBox(height: 6),
                      OrderBadge('${product.discountRate.round()}% off'),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          OrderText(
            'Pickup ${formatJam(start)} – ${formatJam(end)}',
            size: 12,
            color: OrderColors.muted,
          ),
          const OrderDivider(height: 18),
          Row(
            children: [
              Expanded(
                child: OrderText(
                  itemSavings > 0
                      ? 'Save ${formatRupiah(itemSavings)}'
                      : formatRupiah(item.total),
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
                constraints: const BoxConstraints.tightFor(
                  width: 36,
                  height: 34,
                ),
                padding: EdgeInsets.zero,
              ),
              const SizedBox(width: 4),
              _CartStepper(
                name: product.productName,
                quantity: item.quantity,
                onDecrease: onDecrease,
                onIncrease: canIncrease ? onIncrease : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CartStepper extends StatelessWidget {
  final String name;
  final int quantity;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  const _CartStepper({
    required this.name,
    required this.quantity,
    required this.onDecrease,
    required this.onIncrease,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: OrderColors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFDCE6DD)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperCircleButton(
            tooltip: 'Decrease $name',
            icon: Icons.remove,
            onPressed: onDecrease,
            filled: false,
          ),
          SizedBox(
            width: 28,
            child: OrderText(
              '$quantity',
              size: 14,
              bold: true,
              align: TextAlign.center,
            ),
          ),
          _StepperCircleButton(
            tooltip: 'Increase $name',
            icon: Icons.add,
            onPressed: onIncrease,
            filled: true,
          ),
        ],
      ),
    );
  }
}

class _StepperCircleButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool filled;

  const _StepperCircleButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    required this.filled,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: filled && enabled
            ? const Color(0xFFE6EFE3)
            : Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 28,
            height: 28,
            child: Icon(
              icon,
              size: 16,
              color: enabled ? OrderColors.dark : OrderColors.faint,
            ),
          ),
        ),
      ),
    );
  }
}

class _CartOrderSummary extends StatelessWidget {
  final num originalTotal;
  final num savings;

  const _CartOrderSummary({
    required this.originalTotal,
    required this.savings,
  });

  @override
  Widget build(BuildContext context) {
    return OrderPanel(
      title: 'Order summary',
      color: OrderColors.soft,
      outlined: true,
      titleSpacing: 10,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      children: [
        OrderDetailRow('Original total', formatRupiah(originalTotal)),
        const SizedBox(height: 8),
        OrderDetailRow(
          'Total discount',
          savings > 0 ? '−${formatRupiah(savings)}' : 'Rp0',
          valueColor: OrderColors.dark,
        ),
        const SizedBox(height: 8),
        const OrderDetailRow('Service fee', 'Rp0'),
      ],
    );
  }
}

class _CartBottomCheckoutBar extends StatelessWidget {
  final int total;
  final num savings;
  final int totalCount;
  final VoidCallback onCheckout;

  const _CartBottomCheckoutBar({
    required this.total,
    required this.savings,
    required this.totalCount,
    required this.onCheckout,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: OrderColors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFE4ECE5)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Align(
          heightFactor: 1,
          alignment: Alignment.center,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const OrderText(
                          'Total payment',
                          size: 11.5,
                          color: OrderColors.muted,
                        ),
                        const SizedBox(height: 2),
                        OrderText(
                          formatRupiah(total),
                          size: 21,
                          bold: true,
                          color: OrderColors.dark,
                          height: 1.15,
                        ),
                        if (savings > 0)
                          OrderText(
                            'You save ${formatRupiah(savings)}',
                            size: 11,
                            bold: true,
                            color: OrderColors.primary,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  SizedBox(
                    height: 46,
                    child: FilledButton(
                      onPressed: onCheckout,
                      style: FilledButton.styleFrom(
                        backgroundColor: OrderColors.primary,
                        foregroundColor: OrderColors.white,
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        textStyle: OrderTypography.style(
                          size: 14.5,
                          weight: FontWeight.w700,
                        ),
                      ),
                      child: Text('Checkout ($totalCount)'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
