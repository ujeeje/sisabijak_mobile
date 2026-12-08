import 'package:flutter/material.dart';

import '../../authentication/screens/logout_page.dart';
import '../../merchant_product/widgets/merchant_product_ui.dart';
import '../../order/screens/cart_checkout_page.dart';

class ConsumerProfileHeader extends StatelessWidget {
  final bool showLogout;

  const ConsumerProfileHeader({super.key, this.showLogout = false});

  @override
  Widget build(BuildContext context) {
    return MerchantSearchTopBar(
      actionIcon: showLogout
          ? Icons.logout_rounded
          : Icons.shopping_cart_outlined,
      actionTooltip: showLogout ? 'Logout' : 'Cart',
      onActionTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              showLogout ? const LogoutPage() : const CartCheckoutPage(),
        ),
      ),
    );
  }
}
