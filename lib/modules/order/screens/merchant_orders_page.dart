import 'package:flutter/material.dart';

import '../../../common/widgets/merchant_bottom_nav.dart';
import '../../authentication/screens/logout_page.dart';
import '../../landing/screens/home_merchant_page.dart';
import '../../catalog/widgets/product_card.dart';
import '../../consumer_profile/screens/consumer_profile_page.dart';
import '../../merchant_product/screens/my_products_page.dart';
import '../../merchant_product/widgets/merchant_product_ui.dart';
import '../models/order_preview.dart';
import '../widgets/order_widgets.dart';
import 'qr_validator_page.dart';

class MerchantOrdersPage extends StatelessWidget {
  final bool preview;
  const MerchantOrdersPage({super.key, this.preview = OrderPreview.enabled});

  void _openValidator(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => QrValidatorPage(preview: preview)),
    );
  }

  @override
  Widget build(BuildContext context) {
    const heading = OrderPageHeading(
      'Incoming Orders',
      'Manage orders and validate QR codes at pickup.',
    );
    return DefaultTabController(
      length: 2,
      child: OrderScaffold(
        onBack: () => orderGoBack(context, const MyProductsPage()),
        topBar: preview
            ? null
            : MerchantSearchTopBar(
                onLogoutTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LogoutPage()),
                ),
              ),
        body: preview
            ? OrderBody(
                children: [
                  heading,
                  const SizedBox(height: 4),
                  const _BalanceCard(preview: true),
                  const SizedBox(height: 12),
                  _OrderListHeading(onInput: () => _openValidator(context)),
                  const SizedBox(height: 8),
                  _PreviewIncomingOrder(onOpen: () => _openValidator(context)),
                  const SizedBox(height: 12),
                  _PreviewOrderDetail(
                    onValidate: () => _openValidator(context),
                  ),
                  const SizedBox(height: 10),
                  const OrderText(
                    'Design preview · sample order data.',
                    align: TextAlign.center,
                    size: 11,
                    color: OrderColors.muted,
                  ),
                ],
              )
            : Column(
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: const Padding(
                      padding: EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          heading,
                          OrderTabs(
                            tabs: [
                              Tab(height: 36, text: 'Incoming'),
                              Tab(height: 36, text: 'History'),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        OrderBody(
                          children: [
                            const _BalanceCard(preview: false),
                            const SizedBox(height: 14),
                            _OrderListHeading(
                              onInput: () => _openValidator(context),
                            ),
                            const SizedBox(height: 8),
                            const OrderNotice(
                              'Orders will appear once the merchant account and order service are connected.',
                            ),
                            const SizedBox(height: 12),
                            OrderPanel(
                              color: OrderColors.soft,
                              outlined: true,
                              children: [
                                OrderEmptyState(
                                  icon: Icons.inbox_outlined,
                                  title: 'No incoming orders yet',
                                  message: 'Paid orders awaiting pickup will appear here.',
                                  action: OrderButton(
                                    'Validate Claim QR',
                                    icon: Icons.qr_code_scanner,
                                    onPressed: () => _openValidator(context),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        OrderBody(
                          children: [
                            const OrderPanel(
                              title: 'Sales balance',
                              children: [
                                OrderText(
                                  'Balance unavailable',
                                  size: 22,
                                  bold: true,
                                  color: OrderColors.dark,
                                ),
                                SizedBox(height: 12),
                                OrderButton(
                                  'Withdraw balance',
                                  onPressed: null,
                                  outline: true,
                                ),
                                SizedBox(height: 8),
                                OrderText(
                                  'Balance and withdrawals are available once the wallet service is connected.',
                                  size: 12,
                                  color: OrderColors.muted,
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            OrderButton(
                              'Validate Claim QR',
                              icon: Icons.qr_code_scanner,
                              onPressed: () => _openValidator(context),
                            ),
                            const SizedBox(height: 14),
                            const OrderPanel(
                              color: OrderColors.soft,
                              outlined: true,
                              children: [
                                OrderEmptyState(
                                  icon: Icons.task_alt,
                                  title: 'No claim history yet',
                                  message: 'Orders successfully claimed by customers will appear here.',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
        bottomNavigationBar: preview
            ? null
            : MerchantBottomNav(
                currentIndex: 2,
                onTap: (index) {
                  final Widget? page = switch (index) {
                    0 => const HomeMerchantPage(),
                    1 => const MyProductsPage(),
                    3 => const ConsumerProfilePage(isMerchant: true),
                    _ => null,
                  };
                  if (page != null) {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => page),
                    );
                  }
                },
              ),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  final bool preview;
  const _BalanceCard({required this.preview});

  @override
  Widget build(BuildContext context) => OrderPanel(
    gradient: OrderColors.balance,
    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
    children: [
      Row(
        children: [
          const OrderRoundIcon(
            Icons.account_balance_wallet_outlined,
            size: 38,
            background: OrderColors.white,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const OrderText(
                  'Available balance',
                  size: 12,
                  color: OrderColors.dark,
                ),
                const SizedBox(height: 2),
                OrderText(
                  preview ? 'Rp0' : 'Balance unavailable',
                  size: preview ? 24 : 14,
                  bold: true,
                  color: OrderColors.dark,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const SizedBox(
            width: 83,
            child: OrderButton(
              'Withdraw',
              onPressed: null,
              minHeight: 34,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    ],
  );
}

class _OrderListHeading extends StatelessWidget {
  final VoidCallback onInput;
  const _OrderListHeading({required this.onInput});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Expanded(
        child: OrderText(
          'Order list',
          size: 17,
          bold: true,
          color: OrderColors.dark,
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: onInput,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              foregroundColor: OrderColors.primary,
            ),
            child: const OrderText(
              'Enter claim code',
              size: 12.5,
              bold: true,
              color: OrderColors.primary,
              align: TextAlign.end,
            ),
          ),
        ),
      ),
    ],
  );
}

class _PreviewIncomingOrder extends StatelessWidget {
  final VoidCallback onOpen;
  const _PreviewIncomingOrder({required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final item = OrderPreview.items().single;
    return Material(
      color: OrderColors.soft,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: Color(0xFF89A989), width: 1.2),
      ),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(15),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Expanded(
                    child: OrderText(
                      OrderPreview.merchantId,
                      size: 14,
                      bold: true,
                    ),
                  ),
                  OrderBadge('Ready for pickup'),
                ],
              ),
              const SizedBox(height: 3),
              const OrderText(
                OrderPreview.buyerName,
                size: 13,
                bold: true,
                height: 1.18,
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: OrderText(
                      '${item.product.productName} (${item.quantity})',
                      size: 12,
                      color: OrderColors.muted,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    flex: 2,
                    child: OrderText(
                      formatRupiah(item.total),
                      size: 15,
                      bold: true,
                      color: OrderColors.dark,
                      align: TextAlign.end,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(width: 5),
                  const Icon(
                    Icons.chevron_right,
                    color: OrderColors.primary,
                    size: 18,
                  ),
                ],
              ),
              const SizedBox(height: 2),
              const OrderText(
                '14:52',
                size: 10.5,
                color: OrderColors.muted,
                height: 1.15,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewOrderDetail extends StatelessWidget {
  final VoidCallback onValidate;
  const _PreviewOrderDetail({required this.onValidate});

  @override
  Widget build(BuildContext context) {
    final item = OrderPreview.items().single;
    return OrderPanel(
      title: 'Order details',
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 14),
      trailing: const OrderBadge('Ready for pickup'),
      titleSpacing: 4,
      children: [
        const OrderText(OrderPreview.merchantId, size: 12.5, bold: true),
        const SizedBox(height: 12),
        const OrderDetailRow(
          'Customer name',
          OrderPreview.buyerName,
          size: 12.5,
        ),
        const SizedBox(height: 8),
        OrderDetailRow('Item', item.product.productName, size: 12.5),
        const SizedBox(height: 8),
        OrderDetailRow('Quantity', '${item.quantity}', size: 12.5),
        const SizedBox(height: 8),
        OrderDetailRow('Total payment', formatRupiah(item.total), size: 12.5),
        const SizedBox(height: 8),
        const OrderDetailRow(
          'Pickup deadline',
          OrderPreview.merchantDeadline,
          size: 12.5,
        ),
        const OrderDivider(height: 24),
        const OrderText(
          'Validate Claim QR',
          size: 15,
          bold: true,
          color: OrderColors.dark,
        ),
        const SizedBox(height: 10),
        Material(
          color: OrderColors.white,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onValidate,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.all(9),
              child: Center(
                child: Image.asset(
                  OrderPreview.claimQrAsset,
                  width: 100,
                  height: 100,
                  filterQuality: FilterQuality.none,
                  semanticLabel: 'Sample claim QR, open code verification',
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        const OrderText(
          'Tap the sample QR to validate the claim.',
          align: TextAlign.center,
          size: 11.7,
          color: OrderColors.muted,
        ),
      ],
    );
  }
}
