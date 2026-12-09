import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';

// warna-warna yang dipake di modul catalog, diambil dari figma
// yang udah ada di AppColors langsung dipake, sisanya ditambahin di sini
class CatalogColors {
  CatalogColors._();

  static const Color forest =
      AppColors.figmaForestBrand; // judul, teks hijau tua
  static const Color pine = AppColors.figmaPinePrimary; // tombol utama
  static const Color mint = AppColors.figmaMintTopBar; // top navbar
  static const Color orange = AppColors.secondary; // harga & rating
  static const Color red = AppColors.figmaDangerRed; // diskon & hapus
  static const Color grey = Color(0xFF6B6B6B); // teks kecil abu
  static const Color cardBorder = Color(0xFFE3EDE5); // garis kartu
  static const Color myReview = Color(0xFFEAF5EC); // background review sendiri
  static const Color field = Color(0xFFF6F6F6); // background kolom komentar
  static const Color fieldBorder = Color(0xFFD9D9D9);

  // gradasi hijau buat kotak info pickup di detail produk
  static const LinearGradient infoGradient = LinearGradient(
    colors: [Color(0xFF6EAF7B), Color(0xFFE2F2E5)],
  );
}

// tombol kotak hijau kecil di kanan top navbar (cart / login)
class CatalogTopBarButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const CatalogTopBarButton({super.key, required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CatalogColors.pine,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 38,
          height: 36,
          child: Icon(icon, size: 19, color: AppColors.figmaWhite),
        ),
      ),
    );
  }
}

// top navbar halaman katalog: logo + search bar hijau + tombol kanan
class CatalogTopBar extends StatelessWidget {
  final TextEditingController searchController;
  final ValueChanged<String> onSearch;
  final IconData buttonIcon;
  final VoidCallback? onButtonTap;

  const CatalogTopBar({
    super.key,
    required this.searchController,
    required this.onSearch,
    this.buttonIcon = Icons.shopping_cart_outlined,
    this.onButtonTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: CatalogColors.mint,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Row(
        children: [
          // logo sisabijak
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 34,
              height: 34,
              color: AppColors.figmaWhite,
              child: Image.asset(
                'assets/images/tinysisabijaklogo.png',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) =>
                    const Icon(Icons.eco, color: CatalogColors.forest),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // search bar, data dicari ulang pas user tekan enter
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
                    color: AppColors.figmaPlaceholderSearch,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: searchController,
                      onSubmitted: onSearch,
                      textInputAction: TextInputAction.search,
                      cursorColor: AppColors.figmaWhite,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.figmaWhite,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Search here',
                        hintStyle: TextStyle(
                          fontSize: 13,
                          color: AppColors.figmaPlaceholderSearch,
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
          CatalogTopBarButton(icon: buttonIcon, onTap: onButtonTap),
        ],
      ),
    );
  }
}

// top navbar halaman detail: tulisan "← Back" + tombol cart
class CatalogBackTopBar extends StatelessWidget {
  final VoidCallback? onCartTap;

  const CatalogBackTopBar({super.key, this.onCartTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: CatalogColors.mint,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(8),
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 6, horizontal: 2),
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
          if (onCartTap != null)
            CatalogTopBarButton(
              icon: Icons.shopping_cart_outlined,
              onTap: onCartTap,
            )
          else
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 34,
                height: 34,
                color: AppColors.figmaWhite,
                child: Image.asset(
                  'assets/images/tinysisabijaklogo.png',
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) =>
                      const Icon(Icons.eco, color: CatalogColors.forest),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// tombol utama hijau bentuk pill (Add to Cart, Submit review, dll)
class CatalogPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Color color;

  const CatalogPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = CatalogColors.pine,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: AppColors.figmaWhite,
          disabledBackgroundColor: color.withValues(alpha: 0.5),
          disabledForegroundColor: AppColors.figmaWhite,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        child: Text(label),
      ),
    );
  }
}

// tombol outline pill (Cancel di dialog hapus)
class CatalogOutlineButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const CatalogOutlineButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.black,
          side: const BorderSide(color: CatalogColors.forest),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        child: Text(label),
      ),
    );
  }
}
