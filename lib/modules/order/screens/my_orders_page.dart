import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../common/constants/api_endpoints.dart';
import '../../../common/widgets/consumer_bottom_nav.dart';
import '../../authentication/services/auth_service.dart';
import '../../catalog/screens/catalog_page.dart';
import '../../catalog/widgets/product_card.dart';
import '../../consumer_profile/screens/consumer_profile_page.dart';
import '../../landing/screens/home_consumer_page.dart';
import '../models/order_preview.dart';
import '../widgets/order_widgets.dart';
import 'cart_checkout_page.dart';
import 'payment_page.dart';

class MyOrdersPage extends StatefulWidget {
  final bool preview;
  const MyOrdersPage({super.key, this.preview = OrderPreview.enabled});

  @override
  State<MyOrdersPage> createState() => _MyOrdersPageState();
}

class _MyOrdersPageState extends State<MyOrdersPage> {
  static const _statusOptions = {
    'all': 'Semua status',
    'pending': 'Menunggu pembayaran',
    'paid': 'Siap diklaim',
    'completed': 'Selesai',
    'expired': 'Kedaluwarsa',
  };

  String _selectedStatus = 'all';
  String _appliedStatus = 'all';
  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _orders = [];

  @override
  void initState() {
    super.initState();
    // The design preview is isolated from the account and live API.
    if (!widget.preview) _loadOrders();
  }

  @override
  void didUpdateWidget(covariant MyOrdersPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.preview && !widget.preview) _loadOrders();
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
        throw Exception('Gagal mengambil pesanan (${response.statusCode}).');
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map || decoded['orders'] is! List) {
        throw const FormatException('Format riwayat pesanan tidak valid.');
      }
      final loadedOrders = (decoded['orders'] as List)
          .whereType<Map>()
          .map((order) => Map<String, dynamic>.from(order))
          .toList();
      if (!mounted) return;
      setState(() {
        _orders = loadedOrders;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error is ApiException
            ? error.message
            : error.toString();
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _activeOrders => _orders
      .where(
        (order) =>
            order['payment_status'] == 'pending' ||
            order['payment_status'] == 'paid',
      )
      .toList();

  // Keep the existing history API's ability to filter every payment status,
  // including pending and paid, while the Aktif tab shows active orders only.
  List<Map<String, dynamic>> get _filteredOrders => _appliedStatus == 'all'
      ? _orders
      : _orders
            .where((order) => order['payment_status'] == _appliedStatus)
            .toList();

  void _openCatalog() => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const CatalogPage()),
  );

  Widget _historyFilter() => OrderPanel(
    padding: const EdgeInsets.all(12),
    children: [
      const OrderText(
        'Filter status pesanan:',
        size: 12,
        bold: true,
        color: OrderColors.dark,
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: OrderColors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedStatus,
                  isExpanded: true,
                  style: OrderTypography.style(
                    size: 12,
                    color: OrderColors.dark,
                  ),
                  items: _statusOptions.entries
                      .map(
                        (entry) => DropdownMenuItem(
                          value: entry.key,
                          child: Text(
                            entry.value,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedStatus = value);
                    }
                  },
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 80,
            child: OrderButton(
              'Filter',
              minHeight: 42,
              fontSize: 12,
              onPressed: () => setState(() {
                _appliedStatus = _selectedStatus;
              }),
            ),
          ),
        ],
      ),
    ],
  );

  Widget _emptyState({required bool history, bool filtered = false}) =>
      OrderPanel(
        color: OrderColors.soft,
        outlined: true,
        children: [
          OrderEmptyState(
            icon: history ? Icons.history : Icons.receipt_long_outlined,
            title: filtered
                ? 'Tidak ada pesanan untuk status ini'
                : history
                ? 'Belum ada riwayat pesanan'
                : 'Belum ada pesanan aktif',
            message: filtered
                ? 'Coba pilih filter status yang lain.'
                : history
                ? 'Riwayat pesanan kamu akan muncul di sini.'
                : 'Pesanan menunggu pembayaran dan QR klaim siap ambil akan tampil di sini.',
            action: widget.preview && history
                ? OrderButton('Mulai belanja', onPressed: _openCatalog)
                : null,
          ),
        ],
      );

  Widget _liveOrderCard(Map<String, dynamic> order) {
    final status = (order['payment_status'] ?? '').toString();
    final total = num.tryParse('${order['total_price']}') ?? 0;
    final quantity = order['quantity']?.toString() ?? '-';
    final createdAt = DateTime.tryParse('${order['created_at']}')?.toLocal();
    final dateLabel = createdAt == null
        ? '-'
        : '${createdAt.day.toString().padLeft(2, '0')}/'
              '${createdAt.month.toString().padLeft(2, '0')}/${createdAt.year}';
    return OrderPanel(
      padding: const EdgeInsets.all(14),
      children: [
        Row(
          children: [
            Expanded(
              child: OrderText(
                (order['order_number'] ?? 'Pesanan').toString(),
                size: 12,
                color: OrderColors.dark,
                bold: true,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(child: OrderBadge(_statusOptions[status] ?? status)),
          ],
        ),
        const SizedBox(height: 12),
        OrderText(
          (order['product_name'] ?? 'Produk').toString(),
          size: 16,
          bold: true,
        ),
        const SizedBox(height: 4),
        OrderText(
          (order['merchant_name'] ?? 'Mitra SisaBijak').toString(),
          size: 13,
          color: OrderColors.muted,
        ),
        const OrderDivider(),
        Row(
          children: [
            Expanded(child: OrderText('$quantity item - $dateLabel', size: 12)),
            OrderText(
              formatRupiah(total),
              color: OrderColors.dark,
              size: 16,
              bold: true,
            ),
          ],
        ),
      ],
    );
  }

  Widget _liveOrders({required bool history}) {
    final visibleOrders = history ? _filteredOrders : _activeOrders;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: RefreshIndicator(
          color: OrderColors.primary,
          onRefresh: _loadOrders,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              if (history) ...[_historyFilter(), const SizedBox(height: 14)],
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_errorMessage != null)
                OrderPanel(
                  color: OrderColors.soft,
                  outlined: true,
                  children: [
                    OrderEmptyState(
                      icon: Icons.cloud_off_outlined,
                      title: 'Gagal memuat pesanan',
                      message: _errorMessage!,
                      action: OrderButton(
                        'Coba lagi',
                        icon: Icons.refresh,
                        outline: true,
                        onPressed: _loadOrders,
                      ),
                    ),
                  ],
                )
              else if (visibleOrders.isEmpty)
                _emptyState(
                  history: history,
                  filtered: history && _orders.isNotEmpty,
                )
              else ...[
                for (final order in visibleOrders) ...[
                  _liveOrderCard(order),
                  const SizedBox(height: 12),
                ],
              ],
              if (history) ...[
                const SizedBox(height: 12),
                OrderButton('Mulai belanja', onPressed: _openCatalog),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final preview = widget.preview;
    final activeCount = preview ? 1 : _activeOrders.length;
    return DefaultTabController(
      length: 2,
      child: OrderScaffold(
        onBack: () => orderGoBack(context, const HomeConsumerPage()),
        headerAction: preview
            ? null
            : IconButton(
                tooltip: 'Buka Keranjang',
                icon: const Icon(
                  Icons.shopping_bag_outlined,
                  size: 21,
                  color: OrderColors.dark,
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CartCheckoutPage(preview: preview),
                  ),
                ),
              ),
        body: Column(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const OrderPageHeading(
                      'Pesanan Saya',
                      'Lihat status pesanan, SisaBayarQR,\ndan QR klaim.',
                    ),
                    OrderTabs(
                      tabs: [
                        Tab(
                          height: 36,
                          text: activeCount == 0
                              ? 'Aktif'
                              : 'Aktif ($activeCount)',
                        ),
                        const Tab(height: 36, text: 'Riwayat'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  if (preview)
                    const OrderBody(
                      children: [
                        _PreviewOrderCard(),
                        SizedBox(height: 12),
                        OrderText(
                          'Pratinjau desain · data pesanan contoh.',
                          align: TextAlign.center,
                          color: OrderColors.muted,
                          size: 11,
                        ),
                      ],
                    )
                  else
                    _liveOrders(history: false),
                  if (preview)
                    OrderBody(children: [_emptyState(history: true)])
                  else
                    _liveOrders(history: true),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: preview
            ? null
            : ConsumerBottomNav(
                currentIndex: 2,
                onTap: (index) {
                  final Widget? page = switch (index) {
                    0 => const HomeConsumerPage(),
                    1 => const CatalogPage(),
                    3 => const ConsumerProfilePage(),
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

class _PreviewOrderCard extends StatelessWidget {
  const _PreviewOrderCard();

  @override
  Widget build(BuildContext context) {
    final item = OrderPreview.items().single;
    final product = item.product;
    return OrderPanel(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: OrderColors.gentle,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Row(
            children: [
              OrderRoundIcon(
                Icons.schedule,
                size: 32,
                color: OrderColors.white,
                background: OrderColors.primary,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    OrderText(
                      'Menunggu pembayaran',
                      size: 15,
                      bold: true,
                      color: OrderColors.dark,
                    ),
                    SizedBox(height: 2),
                    OrderText(
                      OrderPreview.consumerId,
                      size: 12,
                      color: OrderColors.dark,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            OrderProductPhoto(url: product.photoUrl, size: 90),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  OrderText(
                    product.merchantName,
                    size: 12.5,
                    color: OrderColors.muted,
                  ),
                  const SizedBox(height: 5),
                  OrderText(product.productName, size: 16, bold: true),
                  const SizedBox(height: 9),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OrderText(
                        formatRupiah(item.total),
                        size: 22,
                        bold: true,
                        color: OrderColors.dark,
                      ),
                      OrderText('× ${item.quantity}', size: 14),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const OrderDivider(height: 26),
        OrderMeta(
          icon: Icons.location_on_outlined,
          label: 'Alamat Toko',
          value: product.address,
        ),
        const SizedBox(height: 16),
        const OrderMeta(
          icon: Icons.schedule,
          label: 'Batas Pengambilan',
          value: OrderPreview.consumerDeadline,
        ),
        const SizedBox(height: 30),
        OrderButton(
          'Lanjutkan Pembayaran',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  PaymentPage(items: OrderPreview.items(), preview: true),
            ),
          ),
        ),
      ],
    );
  }
}
