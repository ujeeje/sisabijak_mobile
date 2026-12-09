import 'package:flutter/material.dart';

import '../../../common/widgets/merchant_bottom_nav.dart';
import '../../authentication/screens/logout_page.dart';
import '../../authentication/services/auth_service.dart';
import '../../landing/screens/home_merchant_page.dart';
import '../../catalog/widgets/product_card.dart';
import '../../consumer_profile/screens/consumer_profile_page.dart';
import '../../merchant_product/screens/my_products_page.dart';
import '../../merchant_product/widgets/merchant_product_ui.dart';
import '../models/order_preview.dart';
import '../services/order_service.dart';
import '../widgets/order_widgets.dart';
import 'qr_validator_page.dart';

class MerchantOrdersPage extends StatefulWidget {
  final bool preview;
  const MerchantOrdersPage({super.key, this.preview = OrderPreview.enabled});

  @override
  State<MerchantOrdersPage> createState() => _MerchantOrdersPageState();
}

class _MerchantOrdersPageState extends State<MerchantOrdersPage> {
  bool _isLoading = false;
  bool _isWithdrawing = false;
  String? _errorMessage;
  int _balance = 0;
  List<Map<String, dynamic>> _incomingOrders = [];
  List<Map<String, dynamic>> _historyOrders = [];

  @override
  void initState() {
    super.initState();
    if (!widget.preview) {
      _loadOrders();
    }
  }

  Future<void> _loadOrders() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final data = await OrderService.instance.fetchMerchantOrders();
      if (!mounted) return;
      setState(() {
        _balance = (data['balance'] as num?)?.toInt() ?? 0;
        _incomingOrders = (data['incoming_orders'] as List? ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _historyOrders = (data['history_orders'] as List? ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not load merchant orders.';
        _isLoading = false;
      });
    }
  }

  Future<void> _withdraw() async {
    setState(() => _isWithdrawing = true);
    try {
      final res = await OrderService.instance.withdraw();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text((res['message'] ?? 'Balance withdrawn.').toString()),
        ),
      );
      _loadOrders();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _isWithdrawing = false);
    }
  }

  void _openValidator(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QrValidatorPage(preview: widget.preview),
      ),
    ).then((_) {
      if (!widget.preview) _loadOrders();
    });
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
        topBar: widget.preview
            ? null
            : MerchantSearchTopBar(
                onLogoutTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LogoutPage()),
                ),
              ),
        body: widget.preview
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
                      padding: EdgeInsets.fromLTRB(16, 14, 16, 0),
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
                            _BalanceCard(
                              preview: false,
                              balance: _balance,
                              onWithdraw: _balance > 0 && !_isWithdrawing
                                  ? _withdraw
                                  : null,
                            ),
                            const SizedBox(height: 14),
                            _OrderListHeading(
                              onInput: () => _openValidator(context),
                            ),
                            const SizedBox(height: 8),
                            if (_isLoading)
                              const Center(child: CircularProgressIndicator())
                            else if (_errorMessage != null)
                              OrderNotice(_errorMessage!)
                            else if (_incomingOrders.isEmpty)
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
                              )
                            else
                              for (final o in _incomingOrders) ...[
                                OrderPanel(
                                  title: (o['order_number'] ?? '').toString(),
                                  trailing: const OrderBadge(
                                    'Ready for pickup',
                                  ),
                                  children: [
                                    OrderDetailRow(
                                      'Buyer',
                                      (o['buyer_name'] ?? '-').toString(),
                                    ),
                                    const SizedBox(height: 4),
                                    OrderDetailRow(
                                      'Item',
                                      '${o['product_name']} × ${o['quantity']}',
                                    ),
                                    const SizedBox(height: 4),
                                    OrderDetailRow(
                                      'Total',
                                      formatRupiah(
                                        (o['total_price'] as num?) ?? 0,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                              ],
                          ],
                        ),
                        OrderBody(
                          children: [
                            OrderPanel(
                              title: 'Sales balance',
                              children: [
                                OrderText(
                                  formatRupiah(_balance),
                                  size: 22,
                                  bold: true,
                                  color: OrderColors.dark,
                                ),
                                const SizedBox(height: 12),
                                OrderButton(
                                  _isWithdrawing
                                      ? 'Processing...'
                                      : 'Withdraw balance',
                                  onPressed: _balance > 0 && !_isWithdrawing
                                      ? _withdraw
                                      : null,
                                  outline: true,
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
                            if (_historyOrders.isEmpty)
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
                              )
                            else
                              for (final o in _historyOrders) ...[
                                OrderPanel(
                                  title: (o['order_number'] ?? '').toString(),
                                  trailing: const OrderBadge('Completed'),
                                  children: [
                                    OrderDetailRow(
                                      'Buyer',
                                      (o['buyer_name'] ?? '-').toString(),
                                    ),
                                    const SizedBox(height: 4),
                                    OrderDetailRow(
                                      'Total',
                                      formatRupiah(
                                        (o['total_price'] as num?) ?? 0,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                              ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
        bottomNavigationBar: widget.preview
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
  final int balance;
  final VoidCallback? onWithdraw;

  const _BalanceCard({
    required this.preview,
    this.balance = 0,
    this.onWithdraw,
  });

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
                  formatRupiah(balance),
                  size: 22,
                  bold: true,
                  color: OrderColors.dark,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 83,
            child: OrderButton(
              'Withdraw',
              onPressed: onWithdraw,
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
