import 'package:flutter/material.dart';

import '../../../common/widgets/consumer_bottom_nav.dart';
import '../../catalog/screens/catalog_page.dart';
import '../../catalog/widgets/product_card.dart';
import '../../consumer_profile/screens/consumer_profile_page.dart';
import '../../landing/screens/home_consumer_page.dart';
import '../models/order_preview.dart';
import '../widgets/order_widgets.dart';
import 'cart_checkout_page.dart';
import 'payment_page.dart';

class MyOrdersPage extends StatelessWidget {
  final bool preview;
  const MyOrdersPage({super.key, this.preview = OrderPreview.enabled});

  @override
  Widget build(BuildContext context) => DefaultTabController(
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
                      Tab(height: 36, text: preview ? 'Aktif (1)' : 'Aktif'),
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
                OrderBody(
                  children: preview
                      ? [
                          const _PreviewOrderCard(),
                          const SizedBox(height: 12),
                          const OrderText(
                            'Pratinjau desain · data pesanan contoh.',
                            align: TextAlign.center,
                            color: OrderColors.muted,
                            size: 11,
                          ),
                        ]
                      : const [
                          OrderNotice(
                            'Daftar pesanan akan tampil setelah akun dan layanan pesanan terhubung.',
                          ),
                          SizedBox(height: 14),
                          OrderPanel(
                            color: OrderColors.soft,
                            outlined: true,
                            children: [
                              OrderEmptyState(
                                icon: Icons.receipt_long_outlined,
                                title: 'Belum ada pesanan aktif',
                                message: 'Pesanan menunggu pembayaran dan QR klaim siap ambil akan tampil di sini.',
                              ),
                            ],
                          ),
                        ],
                ),
                OrderBody(
                  children: [
                    OrderPanel(
                      color: OrderColors.soft,
                      outlined: true,
                      children: [
                        OrderEmptyState(
                          icon: Icons.history,
                          title: 'Belum ada riwayat pesanan',
                          message: 'Pesanan yang selesai atau kedaluwarsa akan tersimpan di sini.',
                          action: OrderButton(
                            'Mulai belanja',
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const CatalogPage(),
                              ),
                            ),
                          ),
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
