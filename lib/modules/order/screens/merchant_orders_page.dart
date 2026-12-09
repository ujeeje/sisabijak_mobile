import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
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
    final rawUsername = AuthService.instance.currentUser?.username.trim();
    final username = (rawUsername != null && rawUsername.isNotEmpty)
        ? rawUsername
        : 'Merchant';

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
        body: Column(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                        child: Text(
                          'Hello, $username',
                          style: const TextStyle(
                            fontSize: 24,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                            color: AppColors.figmaInkDark,
                          ),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
                        child: OrderTabs(
                          tabs: [
                            Tab(height: 38, text: 'Incoming'),
                            Tab(height: 38, text: 'History'),
                          ],
                        ),
                      ),
                      Expanded(
                        child: TabBarView(
                          children: [
                            _buildIncomingTab(context),
                            _buildHistoryTab(context),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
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

  Widget _buildIncomingTab(BuildContext context) {
    if (widget.preview) {
      return OrderBody(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
        children: [
          const _BalanceCard(preview: true),
          const SizedBox(height: 14),
          _OrderListHeading(onInput: () => _openValidator(context)),
          const SizedBox(height: 8),
          _PreviewIncomingOrder(onOpen: () => _openValidator(context)),
          const SizedBox(height: 12),
          _PreviewOrderDetail(onValidate: () => _openValidator(context)),
        ],
      );
    }

    return RefreshIndicator(
      color: AppColors.figmaPinePrimary,
      onRefresh: _loadOrders,
      child: OrderBody(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
        children: [
          _BalanceCard(
            preview: false,
            balance: _balance,
            onWithdraw: _balance > 0 && !_isWithdrawing ? _withdraw : null,
          ),
          const SizedBox(height: 14),
          _OrderListHeading(onInput: () => _openValidator(context)),
          const SizedBox(height: 8),
          if (_isLoading)
            const SizedBox(
              height: 220,
              child: Center(
                child: CircularProgressIndicator(
                  color: AppColors.figmaPinePrimary,
                ),
              ),
            )
          else if (_errorMessage != null)
            OrderNotice(_errorMessage!)
          else if (_incomingOrders.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
              decoration: BoxDecoration(
                color: AppColors.figmaSageCard,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.figmaBorderMuted),
              ),
              child: const OrderEmptyState(
                icon: Icons.inbox_outlined,
                title: 'No incoming orders yet',
                message: 'Paid orders awaiting pickup will appear here.',
              ),
            )
          else
            for (final order in _incomingOrders) ...[
              _MerchantOrderCard(order: order),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Widget _buildHistoryTab(BuildContext context) {
    if (widget.preview) {
      return OrderBody(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
        children: const [_HistoryEmptyPreview()],
      );
    }

    return RefreshIndicator(
      color: AppColors.figmaPinePrimary,
      onRefresh: _loadOrders,
      child: OrderBody(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
        children: [
          OrderButton(
            'Validate Claim QR',
            icon: Icons.qr_code_scanner,
            onPressed: () => _openValidator(context),
          ),
          const SizedBox(height: 14),
          if (_isLoading)
            const SizedBox(
              height: 220,
              child: Center(
                child: CircularProgressIndicator(
                  color: AppColors.figmaPinePrimary,
                ),
              ),
            )
          else if (_errorMessage != null)
            OrderNotice(_errorMessage!)
          else if (_historyOrders.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
              decoration: BoxDecoration(
                color: AppColors.figmaSageCard,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.figmaBorderMuted),
              ),
              child: const OrderEmptyState(
                icon: Icons.task_alt,
                title: 'No claim history yet',
                message: 'Orders successfully claimed by customers will appear here.',
              ),
            )
          else
            for (final order in _historyOrders) ...[
              _MerchantOrderCard(order: order, completed: true),
              const SizedBox(height: 10),
            ],
        ],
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
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
    decoration: BoxDecoration(
      color: AppColors.figmaSageCard,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.figmaAvailableBorder),
    ),
    child: Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: const BoxDecoration(
            color: AppColors.figmaWhite,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.account_balance_wallet_outlined,
            size: 20,
            color: AppColors.figmaPinePrimary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Available balance',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.figmaPinePrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                formatRupiah(balance),
                style: const TextStyle(
                  fontSize: 22,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                  color: AppColors.figmaPinePrimary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 86,
          child: OrderButton(
            'Withdraw',
            onPressed: onWithdraw,
            minHeight: 34,
            fontSize: 12.5,
          ),
        ),
      ],
    ),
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

class _MerchantOrderCard extends StatelessWidget {
  final Map<String, dynamic> order;
  final bool completed;

  const _MerchantOrderCard({required this.order, this.completed = false});

  @override
  Widget build(BuildContext context) {
    final orderNumber = (order['order_number'] ?? '-').toString();
    final buyer = (order['buyer_name'] ?? '-').toString();
    final item = (order['product_name'] ?? '-').toString();
    final quantity = (order['quantity'] ?? 0).toString();
    final total = (order['total_price'] as num?) ?? 0;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.figmaCreamSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: completed
              ? AppColors.figmaBorderMuted
              : AppColors.figmaAvailableBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  orderNumber,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.figmaInkDark,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: completed
                      ? AppColors.figmaSageCard
                      : AppColors.figmaAvailableBorder,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  completed ? 'Completed' : 'Ready for pickup',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: completed
                        ? AppColors.figmaPinePrimary
                        : AppColors.figmaWhite,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          OrderDetailRow('Buyer', buyer, size: 12.5),
          const SizedBox(height: 4),
          OrderDetailRow('Item', '$item × $quantity', size: 12.5),
          const SizedBox(height: 4),
          OrderDetailRow('Total', formatRupiah(total), size: 12.5),
        ],
      ),
    );
  }
}

class _HistoryEmptyPreview extends StatelessWidget {
  const _HistoryEmptyPreview();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
    decoration: BoxDecoration(
      color: AppColors.figmaSageCard,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.figmaBorderMuted),
    ),
    child: const OrderEmptyState(
      icon: Icons.task_alt,
      title: 'No claim history yet',
      message: 'Orders successfully claimed by customers will appear here.',
    ),
  );
}
