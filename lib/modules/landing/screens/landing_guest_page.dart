import 'package:flutter/material.dart';

import '../../catalog/screens/catalog_page.dart';

class LandingGuestPage extends StatelessWidget {
  const LandingGuestPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const CatalogPage(showAuthActions: true);
  }
}
