import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import '../models/review.dart';

// bottom sheet form review, dipake buat tulis review baru maupun edit review
// hasilnya dikirim balik lewat onSubmit (rating & komentar), yang ngirim ke django halaman detail
class ReviewFormSheet extends StatefulWidget {
  // kalau ada isinya berarti mode edit, form diisi data lama
  final Review? reviewLama;
  // balikin pesan error dari django, null kalau berhasil
  final Future<String?> Function(int rating, String comment) onSubmit;

  const ReviewFormSheet({super.key, this.reviewLama, required this.onSubmit});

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
      setState(() => _error = "Pilih rating dulu ya.");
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
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              modeEdit ? "Edit Review" : "Tulis Review",
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            const Text(
              "Rating kamu",
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            // tombol rating 1-5, yang dipilih jadi oranye
            Wrap(
              spacing: 8,
              children: List.generate(5, (i) {
                final nilai = i + 1;
                return ChoiceChip(
                  label: Text("$nilai ★"),
                  selected: _rating == nilai,
                  showCheckmark: false,
                  selectedColor: AppColors.secondary,
                  labelStyle: TextStyle(
                    color: _rating == nilai
                        ? Colors.white
                        : AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                  onSelected: (_) => setState(() => _rating = nilai),
                );
              }),
            ),
            const SizedBox(height: 16),
            const Text(
              "Komentar kamu",
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _commentController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText:
                    "Ceritain rasanya, porsinya, sama pengalaman pickup...",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              // aturannya disamain sama di django: minimal 5 huruf
              validator: (value) {
                if (value == null || value.trim().length < 5) {
                  return "Komentar minimal 5 huruf.";
                }
                return null;
              },
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: _loading ? null : _kirim,
                child: Text(
                  _loading
                      ? "Menyimpan..."
                      : (modeEdit ? "Simpan Perubahan" : "Kirim Review"),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
