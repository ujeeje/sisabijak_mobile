import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../common/constants/api_endpoints.dart';
import '../../../common/constants/colors.dart';
import '../../authentication/services/auth_service.dart';
import '../../order/screens/cart_checkout_page.dart';
import '../models/product.dart';
import '../models/review.dart';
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
    return "Gagal menyimpan review, coba lagi ya.";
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
  Future<void> _bukaForm({Review? reviewLama}) async {
    final berhasil = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ReviewFormSheet(
        reviewLama: reviewLama,
        onSubmit: (rating, comment) => reviewLama == null
            ? _kirimReviewBaru(rating, comment)
            : _editReview(reviewLama, rating, comment),
      ),
    );
    if (berhasil == true && mounted) {
      _pesan(
        reviewLama == null
            ? "Review berhasil dikirim!"
            : "Review berhasil diubah!",
      );
      _muatUlang();
    }
  }

  // dialog konfirmasi, kalau yakin baru DELETE ke django
  Future<void> _hapusReview(Review review) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Hapus review?"),
        content: const Text("Review kamu bakal dihapus permanen."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text("Batal"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text("Hapus", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (yakin != true) return;

    final response = await http.delete(
      Uri.parse(ApiEndpoints.catalogReviewDetail(review.id)),
      headers: _auth.authHeaders,
    );
    if (!mounted) return;
    if (response.statusCode == 204) {
      _pesan("Review berhasil dihapus.");
      _muatUlang();
    } else {
      _pesan("Gagal menghapus review.");
    }
  }

  void _pesan(String teks) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(teks)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Produk'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<Product>(
        future: _futureProduct,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text("Gagal memuat produk."),
                  TextButton(
                    onPressed: _muatUlang,
                    child: const Text("Coba lagi"),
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
              children: [
                ProductPhoto(url: product.photoUrl, height: 240),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.merchantName,
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        product.productName,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        product.reviewCount > 0
                            ? "★ ${product.avgRating} (${product.reviewCount} review)"
                            : "Belum ada review",
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text(
                            formatRupiah(product.discountPrice),
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppColors.secondary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            formatRupiah(product.realPrice),
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // info stok, jam pickup, lokasi
                      _info(
                        Icons.inventory_2_outlined,
                        "${product.productStock} left",
                      ),
                      _info(
                        Icons.schedule,
                        "Pickup ${formatJam(product.startPickup)} - ${formatJam(product.endPickup)}",
                      ),
                      _info(Icons.location_on_outlined, product.address),
                      const SizedBox(height: 16),
                      // Teruskan produk katalog ke draft keranjang Order System.
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                          ),
                          onPressed:
                              product.productStock > 0 &&
                                  product.endPickup.isAfter(DateTime.now())
                              ? () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => CartCheckoutPage(
                                      initialProduct: product,
                                    ),
                                  ),
                                )
                              : null,
                          child: const Text("Pesan Sekarang"),
                        ),
                      ),
                      const Divider(height: 32),
                      _headerReview(product),
                      const SizedBox(height: 8),
                      _daftarReview(),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // 1 baris info pakai icon di kiri
  Widget _info(IconData icon, String teks) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Expanded(child: Text(teks)),
        ],
      ),
    );
  }

  // judul "Reviews" + tombol tulis review (cuma muncul kalau boleh review)
  Widget _headerReview(Product product) {
    return FutureBuilder<List<Review>>(
      future: _futureReviews,
      builder: (context, snapshot) {
        // cek user ini udah pernah review produk ini atau belum
        final sudahReview = (snapshot.data ?? []).any(
          (review) => review.isMine,
        );
        String? info;
        if (!_auth.isAuthenticated) {
          info = "Login dulu buat nulis review.";
        } else if (sudahReview && !product.canReview) {
          info =
              "Kamu udah review produk ini, bisa diedit atau dihapus di bawah.";
        } else if (!product.canReview) {
          info = "Kamu bisa nulis review setelah pesanan produk ini selesai.";
        }
        return _isiHeaderReview(product, info);
      },
    );
  }

  Widget _isiHeaderReview(Product product, String? info) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Reviews",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            if (product.canReview)
              OutlinedButton(
                onPressed: () => _bukaForm(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                ),
                child: const Text("+ Tulis Review"),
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
                color: AppColors.textSecondary,
              ),
            ),
          ),
      ],
    );
  }

  // daftar review, diambil terpisah dari detail produk
  Widget _daftarReview() {
    return FutureBuilder<List<Review>>(
      future: _futureReviews,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return const Text("Gagal memuat review.");
        }
        final reviews = snapshot.data!;
        if (reviews.isEmpty) {
          return const Text(
            "Belum ada review.",
            style: TextStyle(color: AppColors.textSecondary),
          );
        }
        return Column(children: reviews.map(_kartuReview).toList());
      },
    );
  }

  // 1 kartu review, review punya sendiri dikasih warna beda + tombol edit/hapus
  Widget _kartuReview(Review review) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: review.isMine
            ? const Color(0xFFF1F8E9)
            : const Color(0xFFFAFAFA),
        border: Border.all(
          color: review.isMine ? AppColors.primary : const Color(0xFFE0E0E0),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  review.isMine ? "${review.username} (You)" : review.username,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              Text(
                "★" * review.rating,
                style: const TextStyle(color: AppColors.secondary),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(review.comment),
          if (review.isMine)
            Row(
              children: [
                TextButton(
                  onPressed: () => _bukaForm(reviewLama: review),
                  child: const Text("Edit"),
                ),
                TextButton(
                  onPressed: () => _hapusReview(review),
                  child: const Text(
                    "Hapus",
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
