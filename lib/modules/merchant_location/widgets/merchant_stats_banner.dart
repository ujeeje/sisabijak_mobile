import 'package:flutter/material.dart';

import '../models/merchant_dashboard_stats.dart';

/// Merchant count card shown below the consumer home header.
class MerchantStatsBanner extends StatelessWidget {
  final MerchantDashboardStats stats;

  const MerchantStatsBanner({super.key, required this.stats});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF3F7F4), Color(0xFFEDF4EF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE1EBE4)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'Merchant Bergabung',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF5D6A62),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${stats.joinedMerchants}',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: Color(0xFF18201B),
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }
}
