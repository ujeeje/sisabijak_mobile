import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../common/constants/api_endpoints.dart';
import '../../authentication/services/auth_service.dart';
import '../../catalog/widgets/product_card.dart';

import '../../../common/widgets/consumer_bottom_nav.dart';
import '../../catalog/screens/catalog_page.dart';
import '../../consumer_profile/screens/consumer_profile_page.dart';
import '../../landing/screens/home_consumer_page.dart';
import 'cart_checkout_page.dart';

class MyOrdersPage extends StatefulWidget {
  const MyOrdersPage({super.key});

  @override
  State<MyOrdersPage> createState() => _MyOrdersPageState();
}

class _MyOrdersPageState extends State<MyOrdersPage> {
  static const green = Color(0xFF405C40);
  static const darkGreen = Color(0xFF315438);
  static const paleGreen = Color(0xFFE8F0E5);

  static const Map<String, String> statusOptions = {
    'all': 'Semua status',
    'pending': 'Menunggu pembayaran',
    'paid': 'Siap diklaim',
    'completed': 'Selesai',
    'expired': 'Kedaluwarsa',
  };

  String selectedStatus = 'all';
  String appliedStatus = 'all';
  bool isLoading = true;
  String? errorMessage;
  List<Map<String, dynamic>> orders = [];

  @override
  void initState() {
    super.initState();
    loadOrders();
  }

  Future<void> loadOrders() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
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
        orders = loadedOrders;
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        errorMessage = error.toString();
        isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> get filteredOrders {
    if (appliedStatus == 'all') return orders;
    return orders
        .where((order) => order['payment_status'] == appliedStatus)
        .toList();
  }

  void applyFilter() {
    setState(() => appliedStatus = selectedStatus);
  }

  String statusLabel(String status) => statusOptions[status] ?? status;

  Widget orderContent() {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator(color: green));
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, color: darkGreen, size: 32),
              const SizedBox(height: 10),
              Text(errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: loadOrders,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final visibleOrders = filteredOrders;
    if (visibleOrders.isEmpty) {
      final hasOrders = orders.isNotEmpty;
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 27,
              backgroundColor: paleGreen,
              child: Icon(Icons.folder_outlined, color: darkGreen, size: 27),
            ),
            const SizedBox(height: 15),
            Text(
              hasOrders
                  ? 'Tidak ada pesanan untuk status ini'
                  : 'Belum ada pesanan',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Color(0xFF263B29),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              hasOrders
                  ? 'Coba pilih filter status yang lain.'
                  : 'Riwayat pesanan kamu akan\nmuncul di sini.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                height: 1.5,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: loadOrders,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        itemCount: visibleOrders.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) => orderCard(visibleOrders[index]),
      ),
    );
  }

  Widget orderCard(Map<String, dynamic> order) {
    final status = (order['payment_status'] ?? '').toString();
    final total = num.tryParse('${order['total_price']}') ?? 0;
    final quantity = order['quantity']?.toString() ?? '-';
    final createdAt = DateTime.tryParse('${order['created_at']}')?.toLocal();
    final dateLabel = createdAt == null
        ? '-'
        : '${createdAt.day.toString().padLeft(2, '0')}/'
              '${createdAt.month.toString().padLeft(2, '0')}/${createdAt.year}';

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFDCE5D9)),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  (order['order_number'] ?? 'Pesanan').toString(),
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: paleGreen,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  statusLabel(status),
                  style: const TextStyle(
                    fontSize: 10,
                    color: darkGreen,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            (order['product_name'] ?? 'Produk').toString(),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: darkGreen,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            (order['merchant_name'] ?? 'Mitra SisaBijak').toString(),
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
          const Divider(height: 20),
          Row(
            children: [
              Expanded(child: Text('$quantity item - $dateLabel')),
              Text(
                formatRupiah(total),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: darkGreen,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // HEADER
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () {
                      Navigator.maybePop(context);
                    },
                    icon: const Icon(
                      Icons.arrow_back_ios_new,
                      color: darkGreen,
                      size: 19,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CartCheckoutPage(),
                        ),
                      );
                    },
                    icon: const Icon(
                      Icons.shopping_cart_outlined,
                      color: darkGreen,
                    ),
                  ),
                ],
              ),
            ),

            // PAGE TITLE
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 5, 20, 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Riwayat Pesanan',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: darkGreen,
                  ),
                ),
              ),
            ),

            // FILTER CARD
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 18),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: paleGreen,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Filter status pesanan:',
                    style: TextStyle(fontSize: 11, color: darkGreen),
                  ),

                  const SizedBox(height: 9),

                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 43,
                          padding: const EdgeInsets.symmetric(horizontal: 11),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: selectedStatus,
                              isExpanded: true,
                              icon: const Icon(
                                Icons.keyboard_arrow_down,
                                size: 20,
                              ),
                              style: const TextStyle(
                                fontSize: 11,
                                color: darkGreen,
                              ),
                              items: statusOptions.entries.map((entry) {
                                return DropdownMenuItem(
                                  value: entry.key,
                                  child: Text(entry.value),
                                );
                              }).toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() {
                                    selectedStatus = value;
                                  });
                                }
                              },
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 9),

                      SizedBox(
                        height: 43,
                        child: ElevatedButton(
                          onPressed: applyFilter,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: green,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(22),
                            ),
                          ),
                          child: const Text(
                            'Filter',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ORDER LIST / LOADING / ERROR / EMPTY STATE
            Expanded(child: orderContent()),

            // SHOPPING BUTTON
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 16),
              child: SizedBox(
                width: double.infinity,
                height: 47,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const CatalogPage()),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF294B2E),
                    foregroundColor: Colors.white,
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: const Text(
                    'Mulai belanja',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),

      // BOTTOM NAVIGATION
      bottomNavigationBar: ConsumerBottomNav(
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
    );
  }
}
