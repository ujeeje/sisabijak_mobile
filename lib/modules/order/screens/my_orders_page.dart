import 'package:flutter/material.dart';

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

  String selectedStatus = 'Semua status';
  String appliedStatus = 'Semua status';

  final List<String> statuses = [
    'Semua status',
    'Menunggu pembayaran',
    'Diproses',
    'Selesai',
    'Dibatalkan',
  ];

  void applyFilter() {
    setState(() {
      appliedStatus = selectedStatus;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Filter: $appliedStatus'),
        duration: const Duration(seconds: 2),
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
                              items: statuses.map((status) {
                                return DropdownMenuItem(
                                  value: status,
                                  child: Text(status),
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

            // EMPTY STATE
            const Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 27,
                      backgroundColor: paleGreen,
                      child: Icon(
                        Icons.folder_outlined,
                        color: darkGreen,
                        size: 27,
                      ),
                    ),

                    SizedBox(height: 15),

                    Text(
                      'Belum ada pesanan',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF263B29),
                      ),
                    ),

                    SizedBox(height: 6),

                    Text(
                      'Riwayat pesanan kamu akan\nmuncul di sini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ),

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
