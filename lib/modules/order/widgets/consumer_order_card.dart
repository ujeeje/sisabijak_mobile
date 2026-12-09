import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import '../../catalog/widgets/product_card.dart';
import 'order_widgets.dart';

/// Shared by API orders and the Figma preview so both use the same layout.
class ConsumerOrderCard extends StatelessWidget {
  final String number;
  final String status;
  final String productName;
  final String merchantName;
  final String quantity;
  final num total;
  final String photoUrl;
  final String address;
  final String pickupDeadline;
  final VoidCallback? onContinuePayment;
  final VoidCallback? onShowClaimQr;
  final VoidCallback? onReview;

  const ConsumerOrderCard({
    super.key,
    required this.number,
    required this.status,
    required this.productName,
    required this.merchantName,
    required this.quantity,
    required this.total,
    this.photoUrl = '',
    this.address = 'Store address unavailable',
    this.pickupDeadline = 'Pickup deadline unavailable',
    this.onContinuePayment,
    this.onShowClaimQr,
    this.onReview,
  });

  static String statusLabel(String status) => switch (status) {
    'pending' => 'Awaiting payment',
    'paid' => 'Ready for pickup',
    'completed' => 'Completed',
    'expired' => 'Expired',
    _ => status.isEmpty ? 'Order received' : status,
  };

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFF1F6ED),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFE4F1E3),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              OrderRoundIcon(
                switch (status) {
                  'pending' => Icons.schedule,
                  'paid' => Icons.qr_code_2,
                  'completed' => Icons.check,
                  _ => Icons.receipt_long_outlined,
                },
                size: 32,
                color: OrderColors.white,
                background: OrderColors.dark,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    OrderText(
                      statusLabel(status),
                      size: 14,
                      bold: true,
                      color: OrderColors.dark,
                    ),
                    const SizedBox(height: 2),
                    OrderText(number, size: 11, color: OrderColors.muted),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            OrderProductPhoto(
              url: photoUrl,
              size: 86,
              placeholderLabel: 'Package photo',
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  OrderText(merchantName, size: 12, color: OrderColors.muted),
                  const SizedBox(height: 5),
                  OrderText(productName, size: 15, bold: true),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OrderText(
                        formatRupiah(total),
                        size: 21,
                        bold: true,
                        color: OrderColors.dark,
                      ),
                      OrderText('× $quantity', size: 12),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const OrderDivider(height: 26),
        _OrderInfo(
          icon: Icons.location_on_outlined,
          label: 'Store address',
          value: address,
        ),
        const SizedBox(height: 13),
        _OrderInfo(
          icon: Icons.schedule,
          label: 'Pickup deadline',
          value: pickupDeadline,
        ),
        if (status == 'pending') ...[
          const SizedBox(height: 25),
          Tooltip(
            message: onContinuePayment == null
                ? 'Payment details are not available yet.'
                : 'Continue payment',
            child: ConsumerOrderButton(
              'Continue payment',
              onPressed: onContinuePayment,
            ),
          ),
        ] else if (status == 'paid' && onShowClaimQr != null) ...[
          const SizedBox(height: 25),
          ConsumerOrderButton('Show Claim QR', onPressed: onShowClaimQr),
        ] else if (status == 'completed' && onReview != null) ...[
          const SizedBox(height: 25),
          ConsumerOrderButton('Write Review', onPressed: onReview),
        ],
      ],
    ),
  );
}

class _OrderInfo extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _OrderInfo({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) => Row(
    children: [
      OrderRoundIcon(icon, size: 30, background: const Color(0xFFE8F1E6)),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OrderText(label, size: 10.5, color: OrderColors.muted),
            const SizedBox(height: 2),
            OrderText(value, size: 12.5, bold: true),
          ],
        ),
      ),
    ],
  );
}

class ConsumerOrderButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool shadow;

  const ConsumerOrderButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.shadow = false,
  });

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(30),
      boxShadow: shadow
          ? [
              BoxShadow(
                color: OrderColors.ink.withValues(alpha: 0.12),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ]
          : null,
    ),
    child: SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: OrderColors.dark,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.figmaSageCard,
          disabledForegroundColor: OrderColors.muted,
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: OrderTypography.style(
            size: 13,
            weight: shadow ? FontWeight.w400 : FontWeight.w700,
          ),
          shape: const StadiumBorder(),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(label, textAlign: TextAlign.center),
      ),
    ),
  );
}
