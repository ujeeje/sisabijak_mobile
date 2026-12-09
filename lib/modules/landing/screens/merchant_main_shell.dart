import 'package:flutter/material.dart';

import '../../../common/widgets/merchant_bottom_nav.dart';
import '../../../common/widgets/sliding_tab_body.dart';
import '../../authentication/screens/logout_page.dart';
import '../../catalog/screens/catalog_page.dart';
import '../../consumer_profile/screens/consumer_profile_page.dart';
import '../../merchant_location/controllers/merchant_location_controller.dart';
import '../../merchant_product/screens/my_products_page.dart';
import '../../merchant_product/widgets/merchant_product_ui.dart';
import '../../order/screens/merchant_orders_page.dart';
import 'home_merchant_page.dart';

/// Main shell for Merchant role:
/// - Fixed top bar (logo + search bar + logout button)
/// - Fixed bottom navigation bar (`Home`, `Products`, `Orders`, `Profile`)
/// - Only the middle page body slides horizontally left <-> right when switching tabs.
class MerchantMainShell extends StatefulWidget {
  final int initialIndex;
  final MerchantLocationController? mapController;

  const MerchantMainShell({
    super.key,
    this.initialIndex = 0,
    this.mapController,
  });

  @override
  State<MerchantMainShell> createState() => _MerchantMainShellState();
}

class _MerchantMainShellState extends State<MerchantMainShell> {
  final TextEditingController _searchController = TextEditingController();
  final ValueNotifier<String> _searchQueryNotifier = ValueNotifier<String>('');
  final ValueNotifier<int> _searchSubmitNonce = ValueNotifier<int>(0);

  late final MerchantLocationController _mapController;
  late final bool _ownsMapController;
  late int _currentIndex;
  int _direction = 1;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, 3);
    _ownsMapController = widget.mapController == null;
    _mapController = widget.mapController ?? MerchantLocationController();
    _mapController.initialize();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchQueryNotifier.dispose();
    _searchSubmitNonce.dispose();
    if (_ownsMapController) {
      _mapController.dispose();
    }
    super.dispose();
  }

  void _switchTab(int index) {
    final target = index.clamp(0, 3);
    if (target == _currentIndex) return;
    FocusScope.of(context).unfocus();
    if (_searchController.text.isNotEmpty) {
      _searchController.clear();
      _searchQueryNotifier.value = '';
    }
    setState(() {
      _direction = target > _currentIndex ? 1 : -1;
      _currentIndex = target;
    });
  }

  void _handleSearchSubmitted(String query) {
    _searchQueryNotifier.value = query;
    if (_currentIndex == 1) {
      _searchSubmitNonce.value++;
      return;
    }
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CatalogPage(initialQuery: trimmed)),
    );
  }

  Widget _buildActiveBody() {
    return switch (_currentIndex) {
      0 => HomeMerchantPage(
        controller: _mapController,
        embeddedInShell: true,
        externalSearchQuery: _searchQueryNotifier,
        onSwitchTab: _switchTab,
      ),
      1 => MyProductsPage(
        embeddedInShell: true,
        externalSearchQuery: _searchQueryNotifier,
        externalSearchSubmit: _searchSubmitNonce,
      ),
      2 => const MerchantOrdersPage(embeddedInShell: true),
      _ => const ConsumerProfilePage(isMerchant: true, embeddedInShell: true),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            MerchantSearchTopBar(
              key: const ValueKey('merchant-shell-top-bar'),
              searchController: _searchController,
              onSearchChanged: (value) => _searchQueryNotifier.value = value,
              onSearchSubmitted: _handleSearchSubmitted,
              onLogoutTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LogoutPage()),
              ),
            ),
            Expanded(
              child: SlidingTabBody(
                currentIndex: _currentIndex,
                direction: _direction,
                child: _buildActiveBody(),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: MerchantBottomNav(
        key: const ValueKey('merchant-shell-bottom-nav'),
        currentIndex: _currentIndex,
        onTap: _switchTab,
      ),
    );
  }
}
