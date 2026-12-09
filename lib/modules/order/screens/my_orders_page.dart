import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../common/utils/tab_slide_route.dart';
import '../../../common/widgets/consumer_bottom_nav.dart';
import '../../../common/constants/api_endpoints.dart';
import '../../authentication/services/auth_service.dart';
import '../../catalog/screens/catalog_page.dart';
import '../../catalog/screens/product_detail_page.dart';
import '../../catalog/widgets/catalog_ui.dart';
import '../../landing/screens/home_consumer_page.dart';
import '../models/order_preview.dart';
import '../utils/claim_qr_generator.dart';
import '../utils/qr_downloader.dart';
import '../widgets/consumer_order_card.dart';
import '../widgets/order_widgets.dart';
import 'cart_page.dart';
import 'payment_page.dart';

class MyOrdersPage extends StatefulWidget {
  final bool preview;
  final bool embeddedInShell;
  final ValueListenable<String>? externalSearchQuery;
  final ValueChanged<int>? onSwitchTab;

  const MyOrdersPage({
    super.key,
    this.preview = OrderPreview.enabled,
    this.embeddedInShell = false,
    this.externalSearchQuery,
    this.onSwitchTab,
  });

  @override
  State<MyOrdersPage> createState() => _MyOrdersPageState();
}

class _MyOrdersPageState extends State<MyOrdersPage>
    with SingleTickerProviderStateMixin {
  static const _statusOptions = {
    'all': 'All statuses',
    'completed': 'Completed',
    'expired': 'Expired',
  };

  late final TabController _tabs;
  final _searchController = TextEditingController();
  String _appliedStatus = 'all';
  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _orders = [];

  bool get _history => _tabs.index == 1;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this)..addListener(_refreshView);
    _searchController.addListener(_refreshView);
    widget.externalSearchQuery?.addListener(_onExternalSearchChanged);
    if (widget.externalSearchQuery != null) {
      _searchController.text = widget.externalSearchQuery!.value;
    }
    // The Figma preview never reads or changes a real account's orders.
    if (!widget.preview) _loadOrders();
  }

  void _onExternalSearchChanged() {
    final next = widget.externalSearchQuery?.value ?? '';
    if (_searchController.text != next) {
      _searchController.text = next;
    }
  }

  void _refreshView() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant MyOrdersPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.externalSearchQuery != widget.externalSearchQuery) {
      oldWidget.externalSearchQuery?.removeListener(_onExternalSearchChanged);
      widget.externalSearchQuery?.addListener(_onExternalSearchChanged);
    }
    if (oldWidget.preview != widget.preview) {
      _searchController.clear();
      _appliedStatus = 'all';
      if (!widget.preview) _loadOrders();
    }
  }

  @override
  void dispose() {
    widget.externalSearchQuery?.removeListener(_onExternalSearchChanged);
    _tabs.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadOrders() async {
    if (widget.preview) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final response = await AuthService.instance.get(
        ApiEndpoints.consumerOrders,
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Failed to load orders (${response.statusCode}).');
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map || decoded['orders'] is! List) {
        throw const FormatException('Invalid order history response.');
      }
      final loadedOrders = (decoded['orders'] as List)
          .whereType<Map>()
          .map((order) => Map<String, dynamic>.from(order))
          .toList();
      if (!mounted || widget.preview) return;
      setState(() {
        _orders = loadedOrders;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted || widget.preview) return;
      setState(() {
        _errorMessage = error is ApiException
            ? error.message
            : error.toString();
        _isLoading = false;
      });
    }
  }

  bool _isOrderExpired(Map<String, dynamic> order) {
    final status = order['payment_status'];
    if (status == 'expired') return true;
    if (status == 'pending') {
      final created = DateTime.tryParse('${order['created_at']}');
      if (created != null &&
          DateTime.now().isAfter(created.add(const Duration(minutes: 15)))) {
        return true;
      }
    }
    return false;
  }

  List<Map<String, dynamic>> get _activeOrders => _orders
      .where(
        (order) =>
            !_isOrderExpired(order) &&
            (order['payment_status'] == 'pending' ||
                order['payment_status'] == 'paid'),
      )
      .toList();

  List<Map<String, dynamic>> get _historyOrders => _orders
      .where(
        (order) =>
            _isOrderExpired(order) || order['payment_status'] == 'completed',
      )
      .toList();

  List<Map<String, dynamic>> _visibleOrders({required bool history}) {
    final source = widget.preview
        ? history
              ? <Map<String, dynamic>>[]
              : [_previewOrder]
        : history
        ? _historyOrders
        : _activeOrders;
    final query = _searchController.text.trim().toLowerCase();
    return source.where((order) {
      if (history && _appliedStatus != 'all') {
        if (_appliedStatus == 'expired') {
          if (!_isOrderExpired(order)) return false;
        } else if (order['payment_status'] != _appliedStatus) {
          return false;
        }
      }
      return query.isEmpty ||
          [
            order['order_number'],
            order['product_name'],
            order['merchant_name'],
          ].any(
            (value) => (value?.toString() ?? '').toLowerCase().contains(query),
          );
    }).toList();
  }

  Map<String, dynamic> get _previewOrder {
    final item = OrderPreview.items().single;
    return {
      'order_number': OrderPreview.consumerId,
      'payment_status': 'pending',
      'product_name': item.product.productName,
      'merchant_name': item.product.merchantName,
      'quantity': item.quantity,
      'total_price': item.total,
      'photo_url': item.product.photoUrl,
      'address': item.product.address,
      'pickup_label': OrderPreview.consumerDeadline,
    };
  }

  void _openCart() => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => CartPage(preview: widget.preview)),
  );

  Future<void> _showStatusFilter() async {
    final status = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: OrderColors.white,
      builder: (context) {
        var selected = _appliedStatus;
        return StatefulBuilder(
          builder: (context, setModalState) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const OrderText(
                    'Filter order status',
                    size: 20,
                    bold: true,
                    color: OrderColors.dark,
                  ),
                  const SizedBox(height: 16),
                  DropdownButton<String>(
                    value: selected,
                    isExpanded: true,
                    items: _statusOptions.entries
                        .map(
                          (entry) => DropdownMenuItem(
                            value: entry.key,
                            child: Text(entry.value),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setModalState(() => selected = value);
                      }
                    },
                  ),
                  const SizedBox(height: 20),
                  ConsumerOrderButton(
                    'Apply filter',
                    onPressed: () => Navigator.pop(context, selected),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    if (status != null && mounted) {
      setState(() => _appliedStatus = status);
    }
  }

  String _text(Map<String, dynamic> order, String key, String fallback) {
    final value = order[key]?.toString().trim();
    return value == null || value.isEmpty ? fallback : value;
  }

  String _pickupLabel(Map<String, dynamic> order) {
    if (widget.preview) return OrderPreview.consumerDeadline;
    final date = DateTime.tryParse('${order['pickup_deadline']}')?.toLocal();
    if (date == null) return 'Pickup deadline unavailable';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}, '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  void _showClaimQrSheet(Map<String, dynamic> order) {
    final code = _text(order, 'claim_qr_code', 'SBQR-UNAVAILABLE');
    final qrDataUri = _text(order, 'claim_qr_image', '');
    Uint8List? qrBytes;
    if (qrDataUri.contains(',')) {
      try {
        qrBytes = base64Decode(qrDataUri.split(',').last);
      } catch (_) {}
    }
    qrBytes ??= generateClaimQrPng(code);
    final Widget qrWidget = Center(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: OrderColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: OrderColors.border),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Image.memory(
            qrBytes,
            width: 180,
            height: 180,
            filterQuality: FilterQuality.none,
          ),
        ),
      ),
    );
    final messenger = ScaffoldMessenger.of(context);
    var isDownloading = false;
    String? feedbackMessage;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: OrderColors.white,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const OrderText(
                  'Claim QR Code',
                  size: 20,
                  bold: true,
                  color: OrderColors.dark,
                  align: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const OrderText(
                  'Show this QR code to the merchant at pickup.',
                  size: 13,
                  color: OrderColors.muted,
                  align: TextAlign.center,
                ),
                const SizedBox(height: 16),
                qrWidget,
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 12,
                  ),
                  decoration: BoxDecoration(
                    color: OrderColors.soft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: OrderColors.border),
                  ),
                  child: SelectableText(
                    code,
                    textAlign: TextAlign.center,
                    style: OrderTypography.style(
                      size: 20,
                      weight: FontWeight.w700,
                      color: OrderColors.dark,
                    ),
                  ),
                ),
                if (feedbackMessage != null) ...[
                  const SizedBox(height: 10),
                  OrderText(
                    feedbackMessage!,
                    size: 12.5,
                    bold: true,
                    color: OrderColors.primary,
                    align: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 12),
                OrderButton(
                  isDownloading ? 'Downloading...' : 'Download Claim QR',
                  outline: true,
                  onPressed: isDownloading
                      ? null
                      : () async {
                          setSheetState(() {
                            isDownloading = true;
                            feedbackMessage = null;
                          });
                          final status = await downloadQrBytes(
                            qrBytes!,
                            '$code.png',
                          );
                          String nextFeedback;
                          var showSnack = true;
                          if (status == QrDownloadStatus.saved) {
                            nextFeedback = 'Downloaded $code.png';
                          } else if (status == QrDownloadStatus.cancelled) {
                            nextFeedback = 'Download cancelled.';
                            showSnack = false;
                          } else {
                            await Clipboard.setData(ClipboardData(text: code));
                            nextFeedback = 'Claim QR code copied to clipboard.';
                          }
                          if (sheetContext.mounted) {
                            setSheetState(() {
                              isDownloading = false;
                              feedbackMessage = nextFeedback;
                            });
                          }
                          if (showSnack && mounted) {
                            messenger
                              ..removeCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(content: Text(nextFeedback)),
                              );
                          }
                        },
                ),
                const SizedBox(height: 12),
                ConsumerOrderButton(
                  'Close',
                  onPressed: () => Navigator.pop(sheetContext),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _orderCard(Map<String, dynamic> order) {
    final photo = _text(order, 'photo_url', '');
    return ConsumerOrderCard(
      number: _text(order, 'order_number', 'Order'),
      status: _text(order, 'payment_status', ''),
      productName: _text(order, 'product_name', 'Product'),
      merchantName: _text(order, 'merchant_name', 'SisaBijak partner'),
      quantity: _text(order, 'quantity', '-'),
      total: num.tryParse('${order['total_price']}') ?? 0,
      photoUrl: photo.isEmpty
          ? ''
          : Uri.parse(ApiEndpoints.baseUrl).resolve(photo).toString(),
      address: _text(order, 'address', 'Store address unavailable'),
      pickupDeadline: _pickupLabel(order),
      onContinuePayment: widget.preview
          ? () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    PaymentPage(items: OrderPreview.items(), preview: true),
              ),
            )
          : order['payment_status'] == 'pending' && order['id'] is int
          ? () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    PaymentPage(orderId: order['id'] as int, preview: false),
              ),
            )
          : null,
      onShowClaimQr:
          !widget.preview &&
              order['payment_status'] == 'paid' &&
              (order['claim_qr_code']?.toString().isNotEmpty ?? false)
          ? () => _showClaimQrSheet(order)
          : null,
      onReview: !widget.preview && order['payment_status'] == 'completed'
          ? () {
              final productId = _text(order, 'product_id', '');
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => productId.isNotEmpty
                      ? ProductDetailPage(productId: productId)
                      : CatalogPage(
                          initialQuery: _text(order, 'product_name', ''),
                        ),
                ),
              );
            }
          : null,
    );
  }

  Widget _orderList({required bool history}) {
    final visible = _visibleOrders(history: history);
    final loading = !widget.preview && _isLoading;
    final failed = !widget.preview && _errorMessage != null;
    final searching = _searchController.text.trim().isNotEmpty;
    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            color: OrderColors.primary,
            onRefresh: _loadOrders,
            child: CustomScrollView(
              key: PageStorageKey(history ? 'orders-history' : 'orders-active'),
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                if (loading)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (failed)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: OrderEmptyState(
                        icon: Icons.cloud_off_outlined,
                        title: 'Unable to load orders',
                        message: _errorMessage!,
                        action: ConsumerOrderButton(
                          'Try again',
                          onPressed: _loadOrders,
                        ),
                      ),
                    ),
                  )
                else if (visible.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: _OrdersEmptyState(
                          filtered:
                              searching || (history && _appliedStatus != 'all'),
                          history: history,
                          onStartShopping: () {
                            if (widget.onSwitchTab != null) {
                              widget.onSwitchTab!(1);
                              return;
                            }
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const CatalogPage(),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                    sliver: SliverList.separated(
                      itemCount: visible.length,
                      itemBuilder: (_, index) => _orderCard(visible[index]),
                      separatorBuilder: (_, _) => const SizedBox(height: 14),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = widget.preview ? 1 : _activeOrders.length;
    final bodyContent = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: OrderText(
                          'My Orders',
                          size: 24,
                          bold: true,
                          color: OrderColors.dark,
                          height: 1.15,
                        ),
                      ),
                      if (_history && !widget.preview && _orders.isNotEmpty)
                        IconButton(
                          tooltip: 'Filter order status',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          visualDensity: VisualDensity.compact,
                          onPressed: _showStatusFilter,
                          icon: Icon(
                            _appliedStatus == 'all'
                                ? Icons.filter_list
                                : Icons.filter_list_alt,
                            color: OrderColors.dark,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  OrderTabs(
                    controller: _tabs,
                    tabs: [
                      Tab(
                        height: 36,
                        text: activeCount == 0
                            ? 'Active'
                            : 'Active ($activeCount)',
                      ),
                      const Tab(height: 36, text: 'History'),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  _orderList(history: false),
                  _orderList(history: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (widget.embeddedInShell) {
      final theme = Theme.of(context);
      return Theme(
        data: theme.copyWith(
          scaffoldBackgroundColor: OrderColors.white,
          primaryColor: OrderColors.primary,
          colorScheme: theme.colorScheme.copyWith(
            primary: OrderColors.primary,
            onPrimary: OrderColors.white,
            surface: OrderColors.white,
            onSurface: OrderColors.ink,
          ),
          textTheme: theme.textTheme.apply(
            bodyColor: OrderColors.ink,
            displayColor: OrderColors.ink,
          ),
        ),
        child: ColoredBox(color: OrderColors.white, child: bodyContent),
      );
    }

    return OrderScaffold(
      onBack: () => orderGoBack(context, const HomeConsumerPage()),
      topBar: ColoredBox(
        color: CatalogColors.mint,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: CatalogTopBar(
              searchController: _searchController,
              onSearch: (_) => FocusScope.of(context).unfocus(),
              onButtonTap: _openCart,
            ),
          ),
        ),
      ),
      body: bodyContent,
      bottomNavigationBar: ConsumerBottomNav(
        currentIndex: 2,
        onTap: (index) {
          if (index == 2 || index < 0 || index > 3) return;
          Navigator.pushReplacement(
            context,
            buildBottomTabSlideRoute(
              page: HomeConsumerPage(initialIndex: index),
              fromIndex: 2,
              toIndex: index,
            ),
          );
        },
      ),
    );
  }
}

class _OrdersEmptyState extends StatelessWidget {
  final bool filtered;
  final bool history;
  final VoidCallback? onStartShopping;
  const _OrdersEmptyState({
    required this.filtered,
    required this.history,
    this.onStartShopping,
  });

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const OrderRoundIcon(
        Icons.folder_outlined,
        size: 48,
        background: Color(0xFFE8F2E6),
      ),
      const SizedBox(height: 16),
      OrderText(
        filtered ? 'No matching orders' : 'No orders yet',
        size: 18,
        bold: true,
        align: TextAlign.center,
      ),
      const SizedBox(height: 4),
      OrderText(
        filtered
            ? 'Try another search or status filter.'
            : history
            ? 'Your order history will appear\nhere.'
            : 'Your active orders will appear\nhere.',
        size: 16,
        color: OrderColors.muted,
        align: TextAlign.center,
      ),
      if (!filtered && onStartShopping != null) ...[
        const SizedBox(height: 24),
        ConsumerOrderButton('Start shopping', onPressed: onStartShopping),
      ],
    ],
  );
}
