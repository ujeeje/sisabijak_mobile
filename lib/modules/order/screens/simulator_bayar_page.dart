import 'package:flutter/material.dart';

import '../../../common/widgets/admin_bottom_nav.dart';
import '../../catalog/widgets/product_card.dart';
import '../../consumer_profile/screens/generic_profile_page.dart';
import '../models/cart_draft.dart';
import '../models/order_preview.dart';
import '../widgets/order_widgets.dart';
import 'payment_page.dart';

class SimulatorBayarPage extends StatelessWidget {
  final bool preview;
  final List<CartItem> items;
  const SimulatorBayarPage({
    super.key,
    this.preview = OrderPreview.enabled,
    this.items = const [],
  });

  @override
  Widget build(BuildContext context) {
    final displayedItems = preview && items.isEmpty
        ? OrderPreview.items()
        : items;
    final total = displayedItems.fold<int>(0, (sum, item) => sum + item.total);
    final quantity = displayedItems.fold<int>(
      0,
      (sum, item) => sum + item.quantity,
    );

    return OrderScaffold(
      backLabel: 'Kembali',
      onBack: () => orderGoBack(
        context,
        preview
            ? const PaymentPage(preview: true)
            : const GenericProfilePage(title: 'Profil Admin'),
      ),
      body: OrderBody(
        children: [
          const OrderPageHeading(
            'Simulator Pembayaran',
            'Unggah foto atau tangkapan layar bukti\npembayaran untuk pesanan Anda.',
            size: 26.7,
          ),
          const OrderPanel(
            title: 'Bukti Pembayaran',
            padding: EdgeInsets.fromLTRB(16, 14, 16, 11),
            titleSpacing: 8,
            children: [
              _UploadArea(),
              SizedBox(height: 8),
              OrderText(
                'Belum ada file dipilih',
                size: 12,
                color: OrderColors.muted,
              ),
              SizedBox(height: 10),
              OrderButton(
                'Upload Bukti Pembayaran',
                onPressed: null,
                minHeight: 40,
                fontSize: 13.5,
              ),
            ],
          ),
          const SizedBox(height: 12),
          OrderPanel(
            title: 'Rincian Pesanan',
            titleSpacing: 8,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            children: [
              OrderDetailRow(
                'Order ID',
                preview ? OrderPreview.consumerId : '—',
                size: 12.5,
              ),
              const OrderDivider(height: 16),
              OrderDetailRow(
                'Produk',
                displayedItems.isEmpty
                    ? '—'
                    : displayedItems
                          .map((item) => item.product.productName)
                          .join(', '),
                size: 12.5,
              ),
              const OrderDivider(height: 16),
              OrderDetailRow(
                'Jumlah',
                displayedItems.isEmpty ? '—' : '$quantity',
                size: 12.5,
              ),
              const OrderDivider(height: 16),
              OrderDetailRow(
                'Total',
                displayedItems.isEmpty ? '—' : formatRupiah(total),
                valueColor: OrderColors.dark,
                size: 12.5,
              ),
              const OrderDivider(height: 16),
              OrderDetailRow(
                'Status',
                preview ? 'Menunggu pembayaran' : 'Belum ada pesanan',
                size: 12.5,
              ),
              const OrderDivider(height: 16),
              const OrderDetailRow('Bukti', 'Belum diunggah', size: 12.5),
              const OrderDivider(height: 16),
            ],
          ),
          const SizedBox(height: 14),
          const OrderNotice(
            'Upload bukti pembayaran agar tombol konfirmasi tersedia.',
          ),
          const SizedBox(height: 10),
          OrderText(
            preview
                ? 'Pratinjau desain · unggah dan konfirmasi belum terhubung.'
                : 'Unggah, pemeriksaan QR, dan konfirmasi pembayaran belum tersedia pada tahap ini.',
            size: 11.5,
            color: OrderColors.muted,
            align: TextAlign.center,
          ),
          if (!preview) ...[
            const SizedBox(height: 12),
            const OrderButton('Konfirmasi Pembayaran', onPressed: null),
          ],
        ],
      ),
      bottomNavigationBar: preview
          ? null
          : AdminBottomNav(
              currentIndex: 0,
              onTap: (index) {
                if (index == 1) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const GenericProfilePage(title: 'Profil Admin'),
                    ),
                  );
                }
              },
            ),
    );
  }
}

class _UploadArea extends StatelessWidget {
  const _UploadArea();

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: false,
    label: 'Pilih foto bukti pembayaran. Unggah belum terhubung.',
    child: CustomPaint(
      foregroundPainter: const _DashedOutlinePainter(),
      child: Container(
        decoration: BoxDecoration(
          color: OrderColors.soft,
          borderRadius: BorderRadius.circular(13),
        ),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        constraints: const BoxConstraints(minHeight: 110),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            OrderRoundIcon(Icons.file_upload_outlined, size: 34),
            SizedBox(height: 8),
            OrderText(
              'Pilih foto bukti pembayaran',
              size: 13.5,
              bold: true,
              align: TextAlign.center,
            ),
            SizedBox(height: 3),
            OrderText(
              'PNG, JPG, atau WebP · maksimal 5 MB',
              size: 11,
              color: OrderColors.muted,
              align: TextAlign.center,
            ),
          ],
        ),
      ),
    ),
  );
}

class _DashedOutlinePainter extends CustomPainter {
  const _DashedOutlinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final boundary = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.65),
          const Radius.circular(13),
        ),
      );
    final paint = Paint()
      ..color = const Color(0xFF91A98F)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    for (final metric in boundary.computeMetrics()) {
      for (double distance = 0; distance < metric.length; distance += 9) {
        final end = (distance + 5).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedOutlinePainter oldDelegate) => false;
}
