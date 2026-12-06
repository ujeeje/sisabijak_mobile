import 'package:flutter/material.dart';

import '../models/merchant_menu_item.dart';
import 'merchant_menu_card.dart';

/// Section horizontal menu lengkap dengan judul, subjudul, daftar kartu
/// yang bisa di-scroll ke samping, serta progress scrollbar kustom di bawahnya
/// (sesuai desain Figma).
class MerchantMenuCarousel extends StatefulWidget {
  final String title;
  final String subtitle;
  final List<MerchantMenuItem> items;
  final ValueChanged<MerchantMenuItem> onItemTap;
  final Widget? trailingAction;
  final String emptyMessage;

  const MerchantMenuCarousel({
    super.key,
    required this.title,
    required this.subtitle,
    required this.items,
    required this.onItemTap,
    this.trailingAction,
    this.emptyMessage = 'Belum ada menu yang cocok dengan filter saat ini.',
  });

  @override
  State<MerchantMenuCarousel> createState() => _MerchantMenuCarouselState();
}

class _MerchantMenuCarouselState extends State<MerchantMenuCarousel> {
  final ScrollController _scrollController = ScrollController();
  double _scrollProgress = 0.0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxExtent = _scrollController.position.maxScrollExtent;
    final nextProgress = maxExtent <= 0
        ? 0.0
        : (_scrollController.offset / maxExtent).clamp(0.0, 1.0);
    if ((nextProgress - _scrollProgress).abs() > 0.01) {
      setState(() => _scrollProgress = nextProgress);
    }
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Judul & Subjudul section
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF18201B),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF6B7770),
                    ),
                  ),
                ],
              ),
            ),
            if (widget.trailingAction != null) widget.trailingAction!,
          ],
        ),
        const SizedBox(height: 12),

        if (widget.items.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F9F7),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE7EDE9)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: Color(0xFF6B7770),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.emptyMessage,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF5F6D64),
                    ),
                  ),
                ),
              ],
            ),
          )
        else ...[
          SizedBox(
            height: 238,
            child: ListView.separated(
              controller: _scrollController,
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: widget.items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final item = widget.items[index];
                return MerchantMenuCard(
                  item: item,
                  onTap: () => widget.onItemTap(item),
                );
              },
            ),
          ),
          const SizedBox(height: 12),

          // Custom horizontal scroll indicator bar (sesuai desain Figma)
          LayoutBuilder(
            builder: (context, constraints) {
              final trackWidth = constraints.maxWidth;
              final thumbWidth = (trackWidth * 0.62).clamp(80.0, trackWidth);
              final maxOffset = (trackWidth - thumbWidth).clamp(
                0.0,
                trackWidth,
              );
              final thumbLeft = maxOffset * _scrollProgress;

              return Container(
                height: 6,
                width: trackWidth,
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF1EE),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Stack(
                  children: [
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 80),
                      left: thumbLeft,
                      top: 0,
                      bottom: 0,
                      child: Container(
                        width: thumbWidth,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD0D7D2),
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}
