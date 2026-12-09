import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import '../../../common/widgets/consumer_bottom_nav.dart';
import '../../../common/widgets/sliding_tab_body.dart';
import '../../catalog/screens/catalog_page.dart';
import '../../catalog/widgets/catalog_ui.dart';
import '../../consumer_profile/screens/consumer_profile_page.dart';
import '../../merchant_location/controllers/merchant_location_controller.dart';
import '../../merchant_location/screens/merchant_fullscreen_map_page.dart';
import '../../merchant_location/screens/merchant_map_page.dart';
import '../../merchant_location/widgets/merchant_navigation_drawer.dart';
import '../../merchant_product/widgets/merchant_product_ui.dart';
import '../../order/models/cart_draft.dart';
import '../../order/screens/cart_page.dart';
import '../../order/screens/my_orders_page.dart';

/// Main shell for Consumer role:
/// - Fixed top bar (logo drawer trigger + search bar + cart button with live badge)
/// - Fixed bottom navigation bar (`Home`, `Catalog`, `Orders`, `Profile`)
/// - Only the middle page body slides horizontally left <-> right when switching tabs.
class ConsumerMainShell extends StatefulWidget {
  final int initialIndex;
  final MerchantLocationController? mapController;

  const ConsumerMainShell({
    super.key,
    this.initialIndex = 0,
    this.mapController,
  });

  @override
  State<ConsumerMainShell> createState() => _ConsumerMainShellState();
}

class _ConsumerMainShellState extends State<ConsumerMainShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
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

  void _switchTab(int index, {bool keepSearch = false}) {
    final target = index.clamp(0, 3);
    if (target == _currentIndex) return;
    FocusScope.of(context).unfocus();
    if (!keepSearch && _searchController.text.isNotEmpty) {
      _searchController.clear();
      _searchQueryNotifier.value = '';
    }
    setState(() {
      _direction = target > _currentIndex ? 1 : -1;
      _currentIndex = target;
    });
  }

  void _openCart() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CartPage()),
    );
  }

  void _openFullscreenMap() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MerchantFullscreenMapPage(controller: _mapController),
      ),
    );
  }

  void _handleSearchSubmitted(String query) {
    final trimmed = query.trim();
    _searchQueryNotifier.value = query;
    if (_currentIndex == 1) {
      _searchSubmitNonce.value++;
    } else if (_currentIndex == 2) {
      FocusScope.of(context).unfocus();
    } else if (trimmed.isNotEmpty) {
      _switchTab(1, keepSearch: true);
    }
  }

  Widget _buildActiveBody() {
    return switch (_currentIndex) {
      0 => MerchantMapPage(
        controller: _mapController,
        embeddedInShell: true,
        externalSearchQuery: _searchQueryNotifier,
        onSwitchTab: _switchTab,
      ),
      1 => CatalogPage(
        embeddedInShell: true,
        externalSearchQuery: _searchQueryNotifier,
        externalSearchSubmit: _searchSubmitNonce,
      ),
      2 => MyOrdersPage(
        embeddedInShell: true,
        externalSearchQuery: _searchQueryNotifier,
        onSwitchTab: _switchTab,
      ),
      _ => const ConsumerProfilePage(embeddedInShell: true),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.white,
      drawer: MerchantNavigationDrawer(
        onOpenHome: () => _switchTab(0),
        onOpenCatalog: () => _switchTab(1),
        onOpenOrders: () => _switchTab(2),
        onOpenCart: _openCart,
        onOpenProfile: () => _switchTab(3),
        onOpenFullscreenMap: _openFullscreenMap,
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _ConsumerShellTopBar(
              key: const ValueKey('consumer-shell-top-bar'),
              searchController: _searchController,
              onLogoTap: () => _scaffoldKey.currentState?.openDrawer(),
              onSearchChanged: (value) {
                setState(() {});
                _searchQueryNotifier.value = value;
              },
              onClearSearch: () {
                _searchController.clear();
                setState(() {});
                _searchQueryNotifier.value = '';
                if (_currentIndex == 1) {
                  _searchSubmitNonce.value++;
                }
              },
              onSearchSubmitted: _handleSearchSubmitted,
              onCartTap: _openCart,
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
      bottomNavigationBar: ConsumerBottomNav(
        key: const ValueKey('consumer-shell-bottom-nav'),
        currentIndex: _currentIndex,
        onTap: _switchTab,
      ),
    );
  }
}

class _ConsumerShellTopBar extends StatelessWidget {
  final TextEditingController searchController;
  final VoidCallback onLogoTap;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<String> onSearchSubmitted;
  final VoidCallback onCartTap;

  const _ConsumerShellTopBar({
    super.key,
    required this.searchController,
    required this.onLogoTap,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onSearchSubmitted,
    required this.onCartTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.figmaMintTopBar,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Row(
        children: [
          Tooltip(
            message: 'Open navigation menu',
            child: InkWell(
              onTap: onLogoTap,
              borderRadius: BorderRadius.circular(10),
              child: const SisaBijakBrandMark(size: 34, borderRadius: 8),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.figmaPinePrimary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.search,
                    size: 16,
                    color: AppColors.figmaPlaceholderSearch,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: searchController,
                      onChanged: onSearchChanged,
                      onSubmitted: onSearchSubmitted,
                      textInputAction: TextInputAction.search,
                      cursorColor: AppColors.figmaWhite,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.figmaWhite,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search here',
                        hintStyle: const TextStyle(
                          fontSize: 13,
                          color: AppColors.figmaPlaceholderSearch,
                        ),
                        suffixIcon: searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: AppColors.figmaPlaceholderSearch,
                                ),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                onPressed: onClearSearch,
                              )
                            : null,
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          ListenableBuilder(
            listenable: CartDraft.instance,
            builder: (context, _) {
              final int totalQty = CartDraft.instance.items.fold(
                0,
                (sum, item) => sum + item.quantity,
              );
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Tooltip(
                    message: 'Open Cart',
                    child: CatalogTopBarButton(
                      icon: Icons.shopping_cart_outlined,
                      onTap: onCartTap,
                    ),
                  ),
                  if (totalQty > 0)
                    Positioned(
                      top: -5,
                      right: -5,
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 19,
                          minHeight: 19,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: AppColors.figmaForestBrand,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          totalQty > 99 ? '99+' : '$totalQty',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
