import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import '../../authentication/screens/logout_page.dart';
import '../../order/screens/cart_checkout_page.dart';

class ConsumerProfileHeader extends StatelessWidget {
  final bool showLogout;

  const ConsumerProfileHeader({super.key, this.showLogout = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: Image.asset(
            'assets/images/tinysisabijaklogo.png',
            width: 30,
            height: 30,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Container(
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.figmaPinePrimary,
              borderRadius: BorderRadius.circular(11),
            ),
            child: const TextField(
              style: TextStyle(color: Colors.white, fontSize: 12),
              decoration: InputDecoration(
                hintText: 'Search here',
                hintStyle: TextStyle(color: Colors.white70, fontSize: 12),
                prefixIcon: Icon(Icons.search, color: Colors.white70, size: 18),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Material(
          color: AppColors.figmaPinePrimary,
          borderRadius: BorderRadius.circular(11),
          child: IconButton(
            tooltip: showLogout ? 'Logout' : 'Cart',
            visualDensity: VisualDensity.compact,
            color: Colors.white,
            icon: Icon(
              showLogout ? Icons.logout_rounded : Icons.shopping_cart_outlined,
              size: 20,
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    showLogout ? const LogoutPage() : const CartCheckoutPage(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
