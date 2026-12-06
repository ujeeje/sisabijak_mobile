import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import '../../order/models/cart_draft.dart';
import '../models/merchant_menu_item.dart';
import '../utils/location_utils.dart';

/// Modal bottom sheet detail menu sesuai desain Figma kedua:
/// - Foto menu besar dengan sudut membulat + tombol tutup (X) di kanan atas
/// - Judul menu, ikon toko + nama merchant · jarak + rating bintang kuning
/// - Informasi tambahan (jam ambil, dampak CO₂e, tombol "Lihat di Peta")
/// - Deskripsi menu, pengatur jumlah (quantity stepper)
/// - Bar bawah: Harga total & tombol "Tambahkan Menu" terhubung ke [CartDraft]
class MerchantMenuDetailSheet extends StatefulWidget {
  final MerchantMenuItem item;
  final VoidCallback? onFocusMerchantOnMap;
  final VoidCallback? onAddedToCart;

  const MerchantMenuDetailSheet({
    super.key,
    required this.item,
    this.onFocusMerchantOnMap,
    this.onAddedToCart,
  });

  static Future<void> show(
    BuildContext context, {
    required MerchantMenuItem item,
    VoidCallback? onFocusMerchantOnMap,
    VoidCallback? onAddedToCart,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MerchantMenuDetailSheet(
        item: item,
        onFocusMerchantOnMap: onFocusMerchantOnMap,
        onAddedToCart: onAddedToCart,
      ),
    );
  }

  @override
  State<MerchantMenuDetailSheet> createState() =>
      _MerchantMenuDetailSheetState();
}

class _MerchantMenuDetailSheetState extends State<MerchantMenuDetailSheet> {
  int _quantity = 1;

  int get _maxOrderable => widget.item.stock.clamp(1, 10);

  void _handleAddMenu() {
    final product = widget.item.toCatalogProduct();
    int addedCount = 0;

    for (int i = 0; i < _quantity; i++) {
      if (CartDraft.instance.add(product)) {
        addedCount++;
      } else {
        break;
      }
    }

    Navigator.of(context).pop();

    if (addedCount > 0) {
      widget.onAddedToCart?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF1F6E43),
          content: Text(
            '$addedCount× ${widget.item.name} ditambahkan ke keranjang.',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Color(0xFFB71C1C),
          content: Text(
            'Stok batas keranjang tercapai atau waktu pickup sudah berakhir.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final totalPrice = item.price * _quantity;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle kecil
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD9E0DB),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),

              // Foto Hero + Tombol Close (X) persis desain Figma
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: SizedBox(
                  height: 205,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (item.imageUrl.trim().isNotEmpty)
                        Image.network(
                          item.imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _heroPlaceholder(),
                        )
                      else
                        _heroPlaceholder(),

                      // Gradient halus di bagian atas agar tombol X selalu kontras
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: 68,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.45),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                      ),

                      if (item.isSurplusDiscount)
                        Positioned(
                          top: 14,
                          left: 14,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Hemat ${item.discountPercent.round()}%',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),

                      // Tombol close lingkaran putih tipis di kanan atas
                      Positioned(
                        top: 12,
                        right: 12,
                        child: Material(
                          color: Colors.black.withValues(alpha: 0.35),
                          shape: const CircleBorder(),
                          child: InkWell(
                            onTap: () => Navigator.of(context).pop(),
                            customBorder: const CircleBorder(),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  width: 1.6,
                                ),
                              ),
                              child: const Icon(
                                Icons.close_rounded,
                                color: Colors.white,
                                size: 19,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Nama menu
              Text(
                item.name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF18201B),
                ),
              ),
              const SizedBox(height: 6),

              // Baris metadata merchant: ikon toko + nama · jarak + bintang kuning
              Row(
                children: [
                  const Icon(
                    Icons.storefront_outlined,
                    size: 16,
                    color: Color(0xFF7B8780),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${item.merchantName} · ${item.formattedDistance}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF5D6B62),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.star_rounded,
                    size: 17,
                    color: Color(0xFFF5A623),
                  ),
                  const SizedBox(width: 3),
                  Text(
                    item.rating.toStringAsFixed(1),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF3E4A43),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Strip info tambahan: pickup window, stok, CO₂e, & fokus di peta (UX enhancement)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _InfoChip(
                    icon: Icons.schedule_rounded,
                    label: 'Ambil ${item.formattedPickupWindow}',
                  ),
                  _InfoChip(
                    icon: Icons.eco_outlined,
                    label:
                        '-${LocationUtils.formatCarbonKg(item.carbonSavedKg)} kg CO₂e',
                    highlight: true,
                  ),
                  if (widget.onFocusMerchantOnMap != null)
                    InkWell(
                      onTap: () {
                        Navigator.of(context).pop();
                        widget.onFocusMerchantOnMap?.call();
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: const _InfoChip(
                        icon: Icons.map_outlined,
                        label: 'Lihat di Peta',
                        highlight: true,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),

              // Deskripsi menu
              Text(
                item.description,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  color: Color(0xFF55635A),
                ),
              ),
              const SizedBox(height: 18),

              // Pengatur jumlah pesanan (UX enhancement)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Jumlah Pesanan (Stok: ${item.stock})',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF3E4A43),
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F6F3),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE0E8E2)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _QtyButton(
                          icon: Icons.remove_rounded,
                          enabled: _quantity > 1,
                          onTap: () => setState(() => _quantity--),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Text(
                            '$_quantity',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF18201B),
                            ),
                          ),
                        ),
                        _QtyButton(
                          icon: Icons.add_rounded,
                          enabled: _quantity < _maxOrderable,
                          onTap: () => setState(() => _quantity++),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Bar aksi bawah sesuai Figma: Harga besar + tombol "Tambahkan Menu"
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          LocationUtils.formatRupiah(totalPrice),
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF18201B),
                          ),
                        ),
                        if (item.isSurplusDiscount)
                          Text(
                            LocationUtils.formatRupiah(
                              item.originalPrice * _quantity,
                            ),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF8C9A91),
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _handleAddMenu,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFEEF4F0),
                          foregroundColor: const Color(0xFF18201B),
                          elevation: 2,
                          shadowColor: Colors.black.withValues(alpha: 0.14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: const BorderSide(color: Color(0xFFDCE7DF)),
                          ),
                        ),
                        child: const Text(
                          'Tambahkan Menu',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heroPlaceholder() {
    return Container(
      color: const Color(0xFFE9EFEA),
      alignment: Alignment.center,
      child: const Icon(
        Icons.restaurant_menu_rounded,
        size: 46,
        color: Color(0xFF9EB3A4),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool highlight;

  const _InfoChip({
    required this.icon,
    required this.label,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: highlight ? const Color(0xFFEAF4ED) : const Color(0xFFF4F7F5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: highlight ? const Color(0xFFCDE2D3) : const Color(0xFFE4EAE6),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: highlight ? AppColors.primary : const Color(0xFF5D6B62),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: highlight ? AppColors.primary : const Color(0xFF47544C),
            ),
          ),
        ],
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _QtyButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 34,
        height: 34,
        child: Icon(
          icon,
          size: 18,
          color: enabled ? AppColors.primary : const Color(0xFFB5C0B9),
        ),
      ),
    );
  }
}
