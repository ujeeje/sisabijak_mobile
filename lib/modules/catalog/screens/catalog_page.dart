import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../common/constants/api_endpoints.dart';
import '../../../common/widgets/consumer_bottom_nav.dart';
import '../../authentication/screens/login_page.dart';
import '../../authentication/screens/register_page.dart';
import '../../consumer_profile/screens/consumer_profile_page.dart';
import '../../landing/screens/home_consumer_page.dart';
import '../../order/screens/cart_checkout_page.dart';
import '../../order/screens/my_orders_page.dart';
import '../models/product.dart';
import '../widgets/catalog_ui.dart';
import '../widgets/product_card.dart';
import 'product_detail_page.dart';

class CatalogPage extends StatefulWidget {
  // true kalau dibuka sebagai guest (belum login), dari LandingGuestPage
  final bool showAuthActions;

  const CatalogPage({super.key, this.showAuthActions = false});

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
    _futureProducts = fetchProducts();
  }

  @override
  void dispose() {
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
    setState(() => _futureProducts = fetchProducts());
  }

  void _buka(Widget halaman) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => halaman));
  }

  // pindah tab bottom navbar (index 1 = Catalog, halaman ini sendiri)
  void _pindahTab(int index) {
    final Widget? halaman = switch (index) {
      0 => const HomeConsumerPage(),
      2 => const MyOrdersPage(),
      3 => const ConsumerProfilePage(),
      _ => null,
    };
    if (halaman != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => halaman),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final guest = widget.showAuthActions;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // guest: tombol kanan buat login, user login: tombol cart
            CatalogTopBar(
              searchController: _searchController,
              onSearch: (_) => _cariUlang(),
              buttonIcon: guest ? Icons.login : Icons.shopping_cart_outlined,
              onButtonTap: () =>
                  _buka(guest ? const LoginPage() : const CartCheckoutPage()),
            ),
            Expanded(
              child: FutureBuilder<List<Product>>(
                future: _futureProducts,
                builder: (context, snapshot) {
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                    children: [
                      _judul(guest),
                      const SizedBox(height: 16),
                      _filterHarga(),
                      const SizedBox(height: 16),
                      ..._isiProduk(snapshot),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      // guest belum punya home/orders/profile, jadi navbar bawah cuma buat user login
      bottomNavigationBar: guest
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
            fontSize: 30,
            fontWeight: FontWeight.w800,
            color: CatalogColors.forest,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          "Save surplus food from nearby stores at great prices.",
          style: TextStyle(fontSize: 14, color: Colors.black),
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
