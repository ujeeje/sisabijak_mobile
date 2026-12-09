import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../common/constants/api_endpoints.dart';
import '../../../common/utils/tab_slide_route.dart';
import '../../../common/widgets/consumer_bottom_nav.dart';
import '../../authentication/screens/login_page.dart';
import '../../authentication/screens/register_page.dart';
import '../../authentication/services/auth_service.dart';
import '../../landing/screens/home_consumer_page.dart';
import '../../merchant_product/widgets/merchant_product_ui.dart';
import '../../order/screens/cart_page.dart';
import '../models/product.dart';
import '../widgets/catalog_ui.dart';
import '../widgets/product_card.dart';
import 'product_detail_page.dart';

class CatalogPage extends StatefulWidget {
  // true kalau dibuka sebagai guest (belum login), dari LandingGuestPage
  final bool showAuthActions;
  final String? initialQuery;
  final bool embeddedInShell;
  final ValueListenable<String>? externalSearchQuery;
  final ValueListenable<int>? externalSearchSubmit;

  const CatalogPage({
    super.key,
    this.showAuthActions = false,
    this.initialQuery,
    this.embeddedInShell = false,
    this.externalSearchQuery,
    this.externalSearchSubmit,
  });

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final _searchController = TextEditingController();

  // filter harga yang lagi dipilih, nilainya sama kayak di web
  String _harga = "all";
  final Map<String, String> _pilihanHarga = {
    "all": "All",
    "lt15": "< Rp15.000",
    "15to25": "Rp15.000 - Rp25.000",
    "gt25": "> Rp25.000",
  };

  late Future<List<Product>> _futureProducts;

  @override
  void initState() {
    super.initState();
    final initial =
        widget.initialQuery?.trim() ??
        widget.externalSearchQuery?.value.trim() ??
        '';
    if (initial.isNotEmpty) {
      _searchController.text = initial;
    }
    widget.externalSearchQuery?.addListener(_onExternalSearchQueryChanged);
    widget.externalSearchSubmit?.addListener(_onExternalSearchSubmitted);
    _futureProducts = fetchProducts();
  }

  void _onExternalSearchQueryChanged() {
    final next = widget.externalSearchQuery?.value ?? '';
    if (_searchController.text != next) {
      _searchController.text = next;
    }
  }

  void _onExternalSearchSubmitted() {
    if (!mounted) return;
    _onExternalSearchQueryChanged();
    _cariUlang();
  }

  @override
  void didUpdateWidget(covariant CatalogPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.externalSearchQuery != widget.externalSearchQuery) {
      oldWidget.externalSearchQuery?.removeListener(
        _onExternalSearchQueryChanged,
      );
      widget.externalSearchQuery?.addListener(_onExternalSearchQueryChanged);
    }
    if (oldWidget.externalSearchSubmit != widget.externalSearchSubmit) {
      oldWidget.externalSearchSubmit?.removeListener(
        _onExternalSearchSubmitted,
      );
      widget.externalSearchSubmit?.addListener(_onExternalSearchSubmitted);
    }
  }

  @override
  void dispose() {
    widget.externalSearchQuery?.removeListener(_onExternalSearchQueryChanged);
    widget.externalSearchSubmit?.removeListener(_onExternalSearchSubmitted);
    _searchController.dispose();
    super.dispose();
  }

  // ambil data produk dari django (asinkron), terus json-nya diubah jadi list Product
  Future<List<Product>> fetchProducts() async {
    final url = Uri.parse(ApiEndpoints.catalogProducts).replace(
      queryParameters: {"q": _searchController.text.trim(), "harga": _harga},
    );
    final response = await http.get(url);
    final List data = jsonDecode(response.body);
    return data.map((item) => Product.fromJson(item)).toList();
  }

  // dipanggil pas search di-enter atau filter harga diganti
  void _cariUlang() {
    setState(() {
      _futureProducts = fetchProducts();
    });
  }

  void _buka(Widget halaman) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => halaman));
  }

  // pindah tab bottom navbar (index 1 = Catalog, halaman ini sendiri)
  void _pindahTab(int index) {
    if (index == 1 || index < 0 || index > 3) return;
    Navigator.pushReplacement(
      context,
      buildBottomTabSlideRoute(
        page: HomeConsumerPage(initialIndex: index),
        fromIndex: 1,
        toIndex: index,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final guest = widget.showAuthActions;
    final user = AuthService.instance.currentUser;
    final isNonConsumer = user != null && (user.isMerchant || user.isAdmin);
    final bodyList = FutureBuilder<List<Product>>(
      future: _futureProducts,
      builder: (context, snapshot) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
          children: [
            _judul(guest),
            const SizedBox(height: 16),
            _filterHarga(),
            const SizedBox(height: 16),
            ..._isiProduk(snapshot),
          ],
        );
      },
    );

    if (widget.embeddedInShell) {
      return bodyList;
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (isNonConsumer)
              Container(
                width: double.infinity,
                color: CatalogColors.mint,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                child: Row(
                  children: [
                    InkWell(
                      onTap: () => Navigator.pop(context),
                      borderRadius: BorderRadius.circular(8),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: 6,
                          horizontal: 2,
                        ),
                        child: Text(
                          '← Back',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: CatalogColors.pine,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.search,
                              size: 16,
                              color: Color(0xFFD9D9D9),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                onSubmitted: (_) => _cariUlang(),
                                textInputAction: TextInputAction.search,
                                cursorColor: Colors.white,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.white,
                                ),
                                decoration: const InputDecoration(
                                  hintText: 'Search here',
                                  hintStyle: TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFFD9D9D9),
                                  ),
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
                    const SisaBijakBrandMark(size: 34, borderRadius: 8),
                  ],
                ),
              )
            else
              // guest: tombol kanan buat login, user login: tombol cart
              CatalogTopBar(
                searchController: _searchController,
                onSearch: (_) => _cariUlang(),
                buttonIcon: guest ? Icons.login : Icons.shopping_cart_outlined,
                onButtonTap: () =>
                    _buka(guest ? const LoginPage() : const CartPage()),
              ),
            Expanded(child: bodyList),
          ],
        ),
      ),
      // guest & merchant/admin tidak pakai ConsumerBottomNav
      bottomNavigationBar: (guest || isNonConsumer)
          ? null
          : ConsumerBottomNav(currentIndex: 1, onTap: _pindahTab),
    );
  }

  // judul "Catalog" + deskripsi, guest dapet tombol login/register juga
  Widget _judul(bool guest) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Catalog",
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: CatalogColors.forest,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          "Save surplus food from nearby stores at great prices.",
          style: TextStyle(fontSize: 13, color: Colors.black),
        ),
        if (guest) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              _chip("Login", true, () => _buka(const LoginPage())),
              const SizedBox(width: 8),
              _chip("Register", false, () => _buka(const RegisterPage())),
            ],
          ),
        ],
      ],
    );
  }

  // chip filter harga, yang dipilih warnanya hijau tua
  Widget _filterHarga() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _pilihanHarga.entries.map((pilihan) {
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _chip(pilihan.value, _harga == pilihan.key, () {
              _harga = pilihan.key;
              _cariUlang();
            }),
          );
        }).toList(),
      ),
    );
  }

  Widget _chip(String teks, bool dipilih, VoidCallback onTap) {
    return Material(
      color: dipilih ? CatalogColors.pine : Colors.white,
      shape: StadiumBorder(
        side: BorderSide(
          color: dipilih ? CatalogColors.pine : CatalogColors.forest,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            teks,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: dipilih ? Colors.white : CatalogColors.forest,
            ),
          ),
        ),
      ),
    );
  }

  // isi list sesuai status future: loading, error, kosong, atau ada produk
  List<Widget> _isiProduk(AsyncSnapshot<List<Product>> snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const [
        Padding(
          padding: EdgeInsets.only(top: 40),
          child: Center(
            child: CircularProgressIndicator(color: CatalogColors.pine),
          ),
        ),
      ];
    }
    if (snapshot.hasError) {
      return [_pesanKosong("Failed to load the catalog.")];
    }
    final products = snapshot.data!;
    if (products.isEmpty) {
      return [_pesanKosong("No products match your search.")];
    }
    return [
      Text(
        "${products.length} products ready to be saved",
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: CatalogColors.forest,
        ),
      ),
      const SizedBox(height: 16),
      // klik kartu -> buka halaman detail produk
      ...products.map(
        (product) => ProductCard(
          product: product,
          onTap: () => _buka(ProductDetailPage(productId: product.productId)),
        ),
      ),
    ];
  }

  Widget _pesanKosong(String teks) {
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Center(
        child: Text(teks, style: const TextStyle(color: CatalogColors.grey)),
      ),
    );
  }
}
