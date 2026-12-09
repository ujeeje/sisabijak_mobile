import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import '../../../common/utils/tab_slide_route.dart';
import '../../../common/widgets/merchant_bottom_nav.dart';
import '../../landing/screens/home_merchant_page.dart';
import '../../authentication/screens/login_page.dart';
import '../../authentication/screens/logout_page.dart';
import '../../authentication/services/auth_service.dart';
import '../models/merchant_product.dart';
import '../services/merchant_product_service.dart';
import '../widgets/delete_product_dialog.dart';
import '../widgets/merchant_product_card.dart';
import '../widgets/merchant_product_ui.dart';
import 'add_product_page.dart';
import 'edit_product_page.dart';

/// Navigasi bersama untuk `MerchantBottomNav` agar tidak terduplikasi di tiap halaman.
void navigateMerchantBottomTab(
  BuildContext context,
  int index, {
  bool isProductSubPage = false,
}) {
  if (index == 1) {
    if (isProductSubPage && Navigator.canPop(context)) {
      Navigator.pop(context);
    }
    return;
  }

  if (index < 0 || index > 3) return;
  final Widget destination = HomeMerchantPage(initialIndex: index);

  final route = buildBottomTabSlideRoute(
    page: destination,
    fromIndex: 1,
    toIndex: index,
  );
  if (isProductSubPage) {
    Navigator.pushAndRemoveUntil(context, route, (route) => false);
  } else {
    Navigator.pushReplacement(context, route);
  }
}

/// Menangani error API (termasuk sesi 401 berakhir) secara seragam di modul merchant product.
void handleMerchantApiError(
  BuildContext context,
  Object error, {
  required String fallbackMessage,
}) {
  if (error is ApiException && error.statusCode == 401) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error.message),
        backgroundColor: AppColors.figmaDangerRed,
      ),
    );
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
    return;
  }

  final message = error is ApiException ? error.message : fallbackMessage;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), backgroundColor: AppColors.figmaDangerRed),
  );
}

class MyProductsPage extends StatefulWidget {
  final bool embeddedInShell;
  final ValueListenable<String>? externalSearchQuery;
  final ValueListenable<int>? externalSearchSubmit;

  const MyProductsPage({
    super.key,
    this.embeddedInShell = false,
    this.externalSearchQuery,
    this.externalSearchSubmit,
  });

  @override
  State<MyProductsPage> createState() => _MyProductsPageState();
}

class _MyProductsPageState extends State<MyProductsPage> {
  final _searchController = TextEditingController();
  final _service = MerchantProductService.instance;

  Timer? _searchDebounce;
  List<MerchantProduct> _products = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.externalSearchQuery != null) {
      _searchController.text = widget.externalSearchQuery!.value;
      widget.externalSearchQuery!.addListener(_onExternalSearchChanged);
    }
    widget.externalSearchSubmit?.addListener(_onExternalSearchSubmit);
    _loadProducts();
  }

  void _onExternalSearchChanged() {
    final next = widget.externalSearchQuery?.value ?? '';
    if (_searchController.text != next) {
      _searchController.text = next;
      _onSearchChanged(next);
    }
  }

  void _onExternalSearchSubmit() {
    if (!mounted) return;
    _searchController.text = widget.externalSearchQuery?.value ?? '';
    _loadProducts();
  }

  @override
  void didUpdateWidget(covariant MyProductsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.externalSearchQuery != widget.externalSearchQuery) {
      oldWidget.externalSearchQuery?.removeListener(_onExternalSearchChanged);
      widget.externalSearchQuery?.addListener(_onExternalSearchChanged);
    }
    if (oldWidget.externalSearchSubmit != widget.externalSearchSubmit) {
      oldWidget.externalSearchSubmit?.removeListener(_onExternalSearchSubmit);
      widget.externalSearchSubmit?.addListener(_onExternalSearchSubmit);
    }
  }

  @override
  void dispose() {
    widget.externalSearchQuery?.removeListener(_onExternalSearchChanged);
    widget.externalSearchSubmit?.removeListener(_onExternalSearchSubmit);
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final items = await _service.fetchProducts(query: _searchController.text);
      if (!mounted) return;
      setState(() {
        _products = items;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        handleMerchantApiError(
          context,
          e,
          fallbackMessage: 'Your session has ended. Please sign in again.',
        );
        return;
      }
      setState(() {
        _isLoading = false;
        _errorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Could not connect to the server. Pull to try again.';
      });
    }
  }

  void _onSearchChanged(String _) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), _loadProducts);
  }

  Future<void> _openAddProduct() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddProductPage()),
    );
    if (changed == true && mounted) {
      _loadProducts();
    }
  }

  Future<void> _openEditProduct(MerchantProduct product) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => EditProductPage(product: product)),
    );
    if (changed == true && mounted) {
      _loadProducts();
    }
  }

  Future<void> _confirmAndDelete(MerchantProduct product) async {
    final confirmed = await showDeleteProductDialog(
      context,
      productName: product.productName,
    );
    if (!confirmed || !mounted) return;

    try {
      final message = await _service.deleteProduct(product.productId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.figmaPinePrimary,
        ),
      );
      await _loadProducts();
    } catch (e) {
      if (!mounted) return;
      handleMerchantApiError(
        context,
        e,
        fallbackMessage: 'Could not delete the product.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final rawUsername = AuthService.instance.currentUser?.username.trim();
    final username = (rawUsername != null && rawUsername.isNotEmpty)
        ? rawUsername
        : 'Merchant';

    final bodyContent = Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Hello, $username',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: AppColors.figmaForestBrand,
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.figmaCreamSurface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.figmaBorderDark, width: 1),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    color: AppColors.figmaPinePrimary,
                    padding: const EdgeInsets.all(12),
                    child: const Text(
                      'My Products',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.figmaWhite,
                      ),
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.figmaPinePrimary,
                      onRefresh: _loadProducts,
                      child: _buildProductTableBody(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          MerchantPrimaryButton(
            label: '+ Add Product',
            onPressed: _openAddProduct,
          ),
        ],
      ),
    );

    if (widget.embeddedInShell) {
      return bodyContent;
    }

    return Scaffold(
      backgroundColor: AppColors.figmaWhite,
      body: SafeArea(
        child: Column(
          children: [
            MerchantSearchTopBar(
              searchController: _searchController,
              onSearchChanged: _onSearchChanged,
              onSearchSubmitted: (_) => _loadProducts(),
              onLogoutTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LogoutPage()),
                );
              },
            ),
            Expanded(child: bodyContent),
          ],
        ),
      ),
      bottomNavigationBar: MerchantBottomNav(
        currentIndex: 1,
        onTap: (index) => navigateMerchantBottomTab(context, index),
      ),
    );
  }

  Widget _buildProductTableBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.figmaPinePrimary),
      );
    }

    if (_errorMessage != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 40),
          const Icon(
            Icons.error_outline,
            size: 40,
            color: AppColors.figmaDangerRed,
          ),
          const SizedBox(height: 10),
          Text(
            _errorMessage!,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.figmaInkDark),
          ),
          const SizedBox(height: 16),
          Center(
            child: MerchantPrimaryButton(
              label: 'Retry',
              onPressed: _loadProducts,
            ),
          ),
        ],
      );
    }

    if (_products.isEmpty) {
      final hasQuery = _searchController.text.trim().isNotEmpty;
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 48),
          const Icon(
            Icons.inventory_2_outlined,
            size: 44,
            color: AppColors.figmaTextMuted,
          ),
          const SizedBox(height: 10),
          Text(
            hasQuery
                ? 'No products match "${_searchController.text.trim()}".'
                : 'No products yet.\nTap "+ Add Product" below to create one.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              color: AppColors.figmaTextMuted,
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      itemCount: _products.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final product = _products[index];
        return MerchantProductCard(
          product: product,
          onEdit: () => _openEditProduct(product),
          onDelete: () => _confirmAndDelete(product),
        );
      },
    );
  }
}
