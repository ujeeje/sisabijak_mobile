import 'package:flutter/material.dart';

import '../models/review.dart';
import 'catalog_ui.dart';

// bottom sheet form review, dipake buat tulis review baru maupun edit review
// hasilnya dikirim balik lewat onSubmit (rating & komentar), yang ngirim ke django halaman detail
class ReviewFormSheet extends StatefulWidget {
  // kalau ada isinya berarti mode edit, form diisi data lama
  final Review? reviewLama;
  // teks kecil di bawah judul, misal "Croissant · Croissant Corner"
  final String subjudul;
  // balikin pesan error dari django, null kalau berhasil
  final Future<String?> Function(int rating, String comment) onSubmit;

  const ReviewFormSheet({
    super.key,
    this.reviewLama,
    this.subjudul = "",
    required this.onSubmit,
  });

  @override
  State<ReviewFormSheet> createState() => _ReviewFormSheetState();
}

class _ReviewFormSheetState extends State<ReviewFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _commentController;
  int _rating = 0;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _rating = widget.reviewLama?.rating ?? 0;
    _commentController = TextEditingController(
      text: widget.reviewLama?.comment ?? "",
    );
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    // rating wajib dipilih, komentar dicek sama validator di bawah
    if (_rating == 0) {
      setState(() => _error = "Please choose a rating first.");
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });
    final pesanError = await widget.onSubmit(
      _rating,
      _commentController.text.trim(),
    );
    if (!mounted) return;
    if (pesanError == null) {
      // berhasil, tutup bottom sheet
      Navigator.pop(context, true);
    } else {
      setState(() {
        _loading = false;
        _error = pesanError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final modeEdit = widget.reviewLama != null;
    return Padding(
      // biar form ga ketutupan keyboard
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 32,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // garis kecil abu di atas sheet
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: CatalogColors.fieldBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              modeEdit ? "Edit Review" : "Write review",
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: CatalogColors.forest,
              ),
            ),
            if (widget.subjudul.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                widget.subjudul,
                style: const TextStyle(fontSize: 13, color: CatalogColors.grey),
              ),
            ],
            const SizedBox(height: 14),
            _label("Rating"),
            const SizedBox(height: 10),
            // tombol rating 1-5, yang dipilih jadi oranye
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(5, (i) => _chipRating(i + 1)),
            ),
            const SizedBox(height: 14),
            _label("Comment"),
            const SizedBox(height: 10),
            TextFormField(
              controller: _commentController,
              maxLines: 4,
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                hintText: "Share your experience (at least 5 characters)",
                hintStyle: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF9E9E9E),
                ),
                filled: true,
                fillColor: CatalogColors.field,
                contentPadding: const EdgeInsets.all(14),
                enabledBorder: _border(CatalogColors.fieldBorder),
                focusedBorder: _border(CatalogColors.pine),
                errorBorder: _border(CatalogColors.red),
                focusedErrorBorder: _border(CatalogColors.red),
              ),
              // aturannya disamain sama di django: minimal 5 huruf
              validator: (value) {
                if (value == null || value.trim().length < 5) {
                  return "Comment must be at least 5 characters.";
                }
                return null;
              },
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: CatalogColors.red)),
            ],
            const SizedBox(height: 14),
            CatalogPrimaryButton(
              label: _loading
                  ? "Saving..."
                  : (modeEdit ? "Save changes" : "Submit review"),
              onPressed: _loading ? null : _kirim,
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String teks) {
    return Text(
      teks,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: CatalogColors.forest,
      ),
    );
  }

  OutlineInputBorder _border(Color warna) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: warna),
    );
  }

  // 1 chip rating, misal "4★"
  Widget _chipRating(int nilai) {
    final dipilih = _rating == nilai;
    return Material(
      color: dipilih ? CatalogColors.orange : Colors.white,
      shape: StadiumBorder(
        side: BorderSide(
          color: dipilih ? CatalogColors.orange : CatalogColors.fieldBorder,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () => setState(() => _rating = nilai),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Text(
            "$nilai★",
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: dipilih ? Colors.white : CatalogColors.forest,
            ),
          ),
        ),
      ),
    );
  }
}
