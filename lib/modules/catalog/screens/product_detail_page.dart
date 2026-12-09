import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../common/constants/api_endpoints.dart';
import '../../authentication/services/auth_service.dart';
import '../../order/screens/cart_page.dart';
import '../models/product.dart';
import '../models/review.dart';
import '../widgets/catalog_ui.dart';
import '../widgets/product_card.dart';
import '../widgets/review_form_sheet.dart';

// halaman detail produk: info produk, daftar review, tulis/edit/hapus review
class ProductDetailPage extends StatefulWidget {
  final String productId;

  const ProductDetailPage({super.key, required this.productId});

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  // pakai AuthService biar token login ikut kekirim (buat can_review & is_mine)
  final _auth = AuthService.instance;

  late Future<Product> _futureProduct;
  late Future<List<Review>> _futureReviews;

  @override
  void initState() {
    super.initState();
    _futureProduct = fetchProduct();
    _futureReviews = fetchReviews();
  }

  // ambil ulang produk & review, dipanggil abis tulis/edit/hapus review
  void _muatUlang() {
    setState(() {
      _futureProduct = fetchProduct();
      _futureReviews = fetchReviews();
    });
  }

  // ambil detail 1 produk dari django
  Future<Product> fetchProduct() async {
    final response = await _auth.get(
      ApiEndpoints.catalogProductDetail(widget.productId),
    );
    return Product.fromJson(jsonDecode(response.body));
  }

  // ambil semua review produk ini dari django
  Future<List<Review>> fetchReviews() async {
    final response = await _auth.get(
      ApiEndpoints.catalogReviews(widget.productId),
    );
    final List data = jsonDecode(response.body);
    return data.map((item) => Review.fromJson(item)).toList();
  }

  // ambil pesan error pertama dari respons django (misal {"comment": ["..."]})
  String _pesanError(http.Response response) {
    try {
      final data = jsonDecode(response.body);
      if (data is Map && data.isNotEmpty) {
        final pertama = data.values.first;
        if (pertama is List && pertama.isNotEmpty) {
          return pertama.first.toString();
        }
        return pertama.toString();
      }
    } catch (_) {}
    return "Failed to save the review, please try again.";
  }

  // POST review baru
  Future<String?> _kirimReviewBaru(int rating, String comment) async {
    final response = await _auth.post(
      ApiEndpoints.catalogReviews(widget.productId),
      body: {"rating": rating, "comment": comment},
    );
    return response.statusCode == 201 ? null : _pesanError(response);
  }

  // PATCH review lama (AuthService belum punya patch, jadi pakai http langsung + header token)
  Future<String?> _editReview(Review review, int rating, String comment) async {
    final response = await http.patch(
      Uri.parse(ApiEndpoints.catalogReviewDetail(review.id)),
      headers: _auth.authHeaders,
      body: jsonEncode({"rating": rating, "comment": comment}),
    );
    return response.statusCode == 200 ? null : _pesanError(response);
  }

  // buka bottom sheet form review (baru atau edit)
  Future<void> _bukaForm(Product product, {Review? reviewLama}) async {
    final berhasil = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ReviewFormSheet(
        reviewLama: reviewLama,
        subjudul: "${product.productName} · ${product.merchantName}",
        onSubmit: (rating, comment) => reviewLama == null
            ? _kirimReviewBaru(rating, comment)
            : _editReview(reviewLama, rating, comment),
      ),
    );
    if (berhasil == true && mounted) {
      _pesan(reviewLama == null ? "Review submitted!" : "Review updated!");
      _muatUlang();
    }
  }

  // dialog konfirmasi, kalau yakin baru DELETE ke django
  Future<void> _hapusReview(Review review) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => const _DialogHapus(),
    );
    if (yakin != true) return;

    final response = await http.delete(
      Uri.parse(ApiEndpoints.catalogReviewDetail(review.id)),
      headers: _auth.authHeaders,
    );
    if (!mounted) return;
    if (response.statusCode == 204) {
      _pesan("Review deleted.");
      _muatUlang();
    } else {
      _pesan("Failed to delete the review.");
    }
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(teks)));
  }

  void _bukaCart({Product? product}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CartPage(initialProduct: product),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    final isNonConsumer = user != null && (user.isMerchant || user.isAdmin);
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            CatalogBackTopBar(
              onCartTap: isNonConsumer ? null : () => _bukaCart(),
            ),
            Expanded(
              child: FutureBuilder<Product>(
                future: _futureProduct,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: CatalogColors.pine,
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text("Failed to load the product."),
                          TextButton(
                            onPressed: _muatUlang,
                            child: const Text("Try again"),
                          ),
                        ],
                      ),
                    );
                  }
                  final product = snapshot.data!;
                  return RefreshIndicator(
                    // tarik ke bawah buat refresh
                    onRefresh: () async {
                      _muatUlang();
                      await _futureProduct;
                    },
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: ProductPhoto(
                            url: product.photoUrl,
                            height: 200,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _infoAtas(product),
                        const SizedBox(height: 16),
                        _kotakPickup(product),
                        // Teruskan produk katalog ke draft keranjang Order System (khusus Consumer).
                        if (!isNonConsumer) ...[
                          const SizedBox(height: 16),
                          CatalogPrimaryButton(
                            label: "Add to Cart",
                            onPressed:
                                product.productStock > 0 &&
                                    product.endPickup.isAfter(DateTime.now())
                                ? () => _bukaCart(product: product)
                                : null,
                          ),
                        ],
                        const SizedBox(height: 20),
                        _headerReview(product),
                        const SizedBox(height: 12),
                        _daftarReview(product),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // nama toko, nama produk, rating, harga
  Widget _infoAtas(Product product) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          product.merchantName,
          style: const TextStyle(fontSize: 13, color: CatalogColors.grey),
        ),
        const SizedBox(height: 4),
        Text(
          product.productName,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: CatalogColors.forest,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          product.reviewCount > 0
              ? "★ ${product.avgRating} (${product.reviewCount} ${product.reviewCount == 1 ? "review" : "reviews"})"
              : "No reviews yet",
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: CatalogColors.forest,
          ),
        ),
        const SizedBox(height: 4),
        PriceRow(product: product, size: 22),
      ],
    );
  }

  // kotak gradasi hijau isinya stok, jam pickup, lokasi
  Widget _kotakPickup(Product product) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        gradient: CatalogColors.infoGradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          _barisInfo("Stock", "${product.productStock} left"),
          const SizedBox(height: 8),
          _barisInfo(
            "Pickup time",
            "${_hari(product.startPickup)}, ${formatJam(product.startPickup)} - ${formatJam(product.endPickup)}",
          ),
          const SizedBox(height: 8),
          _barisInfo("Location", product.address),
        ],
      ),
    );
  }

  // "Today" kalau pickupnya hari ini, selain itu tanggalnya aja
  String _hari(DateTime waktu) {
    final now = DateTime.now();
    if (waktu.year == now.year &&
        waktu.month == now.month &&
        waktu.day == now.day) {
      return "Today";
    }
    return "${waktu.day}/${waktu.month}/${waktu.year}";
  }

  Widget _barisInfo(String label, String isi) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: CatalogColors.forest,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            isi,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: CatalogColors.forest,
            ),
          ),
        ),
      ],
    );
  }

  // judul "Reviews" + tombol tulis review (cuma muncul kalau boleh review)
  Widget _headerReview(Product product) {
    final user = _auth.currentUser;
    final isNonConsumer = user != null && (user.isMerchant || user.isAdmin);
    return FutureBuilder<List<Review>>(
      future: _futureReviews,
      builder: (context, snapshot) {
        // cek user ini udah pernah review produk ini atau belum
        final sudahReview = (snapshot.data ?? []).any(
          (review) => review.isMine,
        );
        String? info;
        if (!isNonConsumer) {
          if (!_auth.isAuthenticated) {
            info = "Log in to write a review.";
          } else if (sudahReview && !product.canReview) {
            info =
                "You already reviewed this product. You can edit or delete it below.";
          } else if (!product.canReview) {
            info = "You can write a review after your order is completed.";
          }
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Reviews",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: CatalogColors.forest,
                  ),
                ),
                if (!isNonConsumer && product.canReview)
                  OutlinedButton(
                    onPressed: () => _bukaForm(product),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: CatalogColors.forest,
                      side: const BorderSide(color: CatalogColors.forest),
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      minimumSize: const Size(0, 30),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: const Text("+ Write review"),
                  ),
              ],
            ),
            if (info != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  info,
                  style: const TextStyle(
                    fontSize: 12,
                    color: CatalogColors.grey,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  // daftar review, diambil terpisah dari detail produk
  Widget _daftarReview(Product product) {
    return FutureBuilder<List<Review>>(
      future: _futureReviews,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(
              child: CircularProgressIndicator(color: CatalogColors.pine),
            ),
          );
        }
        if (snapshot.hasError) {
          return const Text("Failed to load reviews.");
        }
        final reviews = snapshot.data!;
        if (reviews.isEmpty) {
          return const Text(
            "No reviews yet.",
            style: TextStyle(color: CatalogColors.grey),
          );
        }
        return Column(
          children: reviews.map((r) => _kartuReview(product, r)).toList(),
        );
      },
    );
  }

  // 1 kartu review, review punya sendiri dikasih warna beda + tombol edit/hapus
  Widget _kartuReview(Product product, Review review) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: review.isMine ? CatalogColors.myReview : Colors.white,
        border: Border.all(
          color: review.isMine ? CatalogColors.pine : CatalogColors.cardBorder,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  review.isMine ? "${review.username} (You)" : review.username,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: CatalogColors.forest,
                  ),
                ),
              ),
              Text(
                "★" * review.rating,
                style: const TextStyle(
                  fontSize: 13,
                  color: CatalogColors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(review.comment, style: const TextStyle(fontSize: 13)),
          if (review.isMine &&
              !(_auth.currentUser?.isMerchant == true ||
                  _auth.currentUser?.isAdmin == true)) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                _tombolTeks(
                  "Edit",
                  CatalogColors.pine,
                  () => _bukaForm(product, reviewLama: review),
                ),
                const SizedBox(width: 18),
                _tombolTeks(
                  "Delete",
                  CatalogColors.red,
                  () => _hapusReview(review),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _tombolTeks(String teks, Color warna, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(
          teks,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: warna,
          ),
        ),
      ),
    );
  }
}

// dialog konfirmasi hapus review, bentuknya disamain sama figma
class _DialogHapus extends StatelessWidget {
  const _DialogHapus();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Delete review?",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: CatalogColors.forest,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              "Your review will be permanently deleted.",
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: CatalogOutlineButton(
                    label: "Cancel",
                    onPressed: () => Navigator.pop(context, false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: CatalogPrimaryButton(
                    label: "Delete",
                    color: CatalogColors.red,
                    onPressed: () => Navigator.pop(context, true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
