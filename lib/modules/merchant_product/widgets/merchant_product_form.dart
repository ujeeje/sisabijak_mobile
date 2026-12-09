import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import '../../authentication/widgets/auth_ui_components.dart';
import '../../order/utils/qr_image_decoder.dart';
import '../models/merchant_product.dart';
import 'merchant_product_ui.dart';

/// Hasil pemilihan foto produk dari perangkat via `file_picker`.
class PickedProductPhoto {
  final Uint8List bytes;
  final String filename;

  const PickedProductPhoto({required this.bytes, required this.filename});
}

/// Membuka pemilih foto produk dari galeri/perangkat
/// (`.jpg`, `.jpeg`, `.png`, `.webp`, `.heic`, `.heif`, maks 5 MB).
/// Memakai [FileType.image] + `allowCompression: true` agar di Android membuka
/// Photo Picker/Galeri dan di iOS membuka Photos (`PHPickerViewController`)
/// yang otomatis mengonversi foto HEIC ke format JPEG kompatibel.
Future<PickedProductPhoto?> pickMerchantProductPhoto(
  BuildContext context,
) async {
  final messenger = ScaffoldMessenger.of(context);
  const allowedExtensions = ['jpg', 'jpeg', 'png', 'webp', 'heic', 'heif'];
  const maxBytes = 5 * 1024 * 1024;

  try {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowCompression: true,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;

    final file = result.files.first;
    final bytes = await readPickedFileBytes(file);
    if (bytes == null || bytes.isEmpty) {
      messenger
        ..removeCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Could not read the selected image file.'),
            backgroundColor: AppColors.figmaDangerRed,
          ),
        );
      return null;
    }

    final rawName = file.name.trim();
    final lowerName = rawName.toLowerCase();
    final hasDot = lowerName.contains('.');
    final hasValidExt =
        !hasDot || allowedExtensions.any((ext) => lowerName.endsWith('.$ext'));
    if (!hasValidExt) {
      messenger
        ..removeCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Please choose a .jpg, .jpeg, .png, .webp, or .heic image.',
            ),
            backgroundColor: AppColors.figmaDangerRed,
          ),
        );
      return null;
    }

    if (bytes.length > maxBytes) {
      messenger
        ..removeCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Maximum product photo size is 5 MB.'),
            backgroundColor: AppColors.figmaDangerRed,
          ),
        );
      return null;
    }

    final resolvedName = rawName.isEmpty
        ? 'product.jpg'
        : (hasDot ? rawName : '$rawName.jpg');
    return PickedProductPhoto(bytes: bytes, filename: resolvedName);
  } catch (_) {
    messenger
      ..removeCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Could not open the photo picker. Please try again.'),
          backgroundColor: AppColors.figmaDangerRed,
        ),
      );
    return null;
  }
}

/// Data tervalidasi yang dihasilkan oleh [MerchantProductForm].
class MerchantProductFormResult {
  final String productName;
  final String productStatus;
  final int productStock;
  final double realPrice;
  final double discountRate;
  final DateTime startPickup;
  final DateTime endPickup;

  const MerchantProductFormResult({
    required this.productName,
    required this.productStatus,
    required this.productStock,
    required this.realPrice,
    required this.discountRate,
    required this.startPickup,
    required this.endPickup,
  });
}

/// Layout halaman bersama untuk `AddProductPage` dan `EditProductPage`.
class MerchantProductFormScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final MerchantProduct? initialProduct;
  final bool isSubmitting;
  final Future<void> Function(MerchantProductFormResult data) onSubmit;
  final VoidCallback onCancel;
  final VoidCallback? onPickPhoto;
  final Uint8List? selectedPhotoBytes;
  final String? selectedPhotoName;
  final Widget? bottomNavigationBar;

  const MerchantProductFormScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    this.initialProduct,
    required this.isSubmitting,
    required this.onSubmit,
    required this.onCancel,
    this.onPickPhoto,
    this.selectedPhotoBytes,
    this.selectedPhotoName,
    this.bottomNavigationBar,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.figmaWhite,
      body: SafeArea(
        child: Column(
          children: [
            AuthTopBar(
              backLabel: '← Back',
              isBackEnabled: !isSubmitting,
              onBackPressed: onCancel,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.figmaForestBrand,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11,
                        height: 15 / 11,
                        color: AppColors.figmaTextMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    MerchantProductForm(
                      initialProduct: initialProduct,
                      isSubmitting: isSubmitting,
                      selectedPhotoBytes: selectedPhotoBytes,
                      selectedPhotoName: selectedPhotoName,
                      onPickPhoto: onPickPhoto,
                      onCancel: onCancel,
                      onSubmit: onSubmit,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: bottomNavigationBar,
    );
  }
}

/// Form bersama untuk `Add Your Product` dan `Edit Your Product` sesuai desain Figma.
class MerchantProductForm extends StatefulWidget {
  final MerchantProduct? initialProduct;
  final Future<void> Function(MerchantProductFormResult data) onSubmit;
  final VoidCallback onCancel;
  final VoidCallback? onPickPhoto;
  final Uint8List? selectedPhotoBytes;
  final String? selectedPhotoName;
  final bool isSubmitting;
  final String saveLabel;

  const MerchantProductForm({
    super.key,
    this.initialProduct,
    required this.onSubmit,
    required this.onCancel,
    this.onPickPhoto,
    this.selectedPhotoBytes,
    this.selectedPhotoName,
    this.isSubmitting = false,
    this.saveLabel = 'Save',
  });

  @override
  State<MerchantProductForm> createState() => _MerchantProductFormState();
}

class _MerchantProductFormState extends State<MerchantProductForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _stockController;
  late final TextEditingController _priceController;
  late final TextEditingController _discountController;

  late String _status;
  DateTime? _startPickup;
  DateTime? _endPickup;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    final product = widget.initialProduct;
    _nameController = TextEditingController(text: product?.productName ?? '');
    _stockController = TextEditingController(
      text: product != null ? product.productStock.toString() : '',
    );
    _priceController = TextEditingController(
      text: product != null ? formatPlainThousands(product.realPrice) : '',
    );
    _discountController = TextEditingController(
      text: product != null ? product.discountRate.round().toString() : '',
    );
    _status = product?.productStatus ?? MerchantProduct.statusAvailable;
    if (_status != MerchantProduct.statusAvailable &&
        _status != MerchantProduct.statusSoldOut &&
        _status != MerchantProduct.statusInactive) {
      _status = MerchantProduct.statusAvailable;
    }
    _startPickup = product?.startPickup;
    _endPickup = product?.endPickup;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _stockController.dispose();
    _priceController.dispose();
    _discountController.dispose();
    super.dispose();
  }

  double? _parsePriceInput(String raw) {
    final cleaned = raw.trim().replaceAll('.', '').replaceAll(',', '');
    if (cleaned.isEmpty) return null;
    return double.tryParse(cleaned);
  }

  double? _parseDiscountInput(String raw) {
    final cleaned = raw.trim().replaceAll(',', '.');
    if (cleaned.isEmpty) return 0;
    return double.tryParse(cleaned);
  }

  int? get _discountedPreview {
    final price = _parsePriceInput(_priceController.text);
    if (price == null || price <= 0) return null;
    final discount = (_parseDiscountInput(_discountController.text) ?? 0).clamp(
      0,
      100,
    );
    return (price * (1 - discount / 100)).round();
  }

  Future<void> _pickDateTime({required bool isStart}) async {
    final initial =
        (isStart ? _startPickup : _endPickup) ??
        DateTime.now().add(Duration(hours: isStart ? 1 : 4));

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.figmaPinePrimary,
            onPrimary: AppColors.figmaWhite,
            onSurface: AppColors.figmaInkDark,
          ),
        ),
        child: child!,
      ),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.figmaPinePrimary,
            onPrimary: AppColors.figmaWhite,
            onSurface: AppColors.figmaInkDark,
          ),
        ),
        child: child!,
      ),
    );
    if (pickedTime == null || !mounted) return;

    final combined = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    setState(() {
      _validationError = null;
      if (isStart) {
        _startPickup = combined;
      } else {
        _endPickup = combined;
      }
    });
  }

  void _handleSubmit() {
    setState(() => _validationError = null);

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final name = _nameController.text.trim();
    final stock = int.tryParse(_stockController.text.trim());
    final realPrice = _parsePriceInput(_priceController.text);
    final discountRate = _parseDiscountInput(_discountController.text);

    if (stock == null || stock < 0) {
      setState(() => _validationError = 'Stock must be 0 or greater.');
      return;
    }
    if (realPrice == null || realPrice <= 0) {
      setState(() => _validationError = 'Price must be greater than 0.');
      return;
    }
    if (discountRate == null || discountRate < 0 || discountRate > 100) {
      setState(() => _validationError = 'Discount must be between 0 and 100%.');
      return;
    }
    if (_startPickup == null || _endPickup == null) {
      setState(
        () => _validationError = 'Please select Start Pickup and End Pickup.',
      );
      return;
    }
    if (!_endPickup!.isAfter(_startPickup!)) {
      setState(
        () => _validationError = 'End Pickup must be after Start Pickup.',
      );
      return;
    }

    widget.onSubmit(
      MerchantProductFormResult(
        productName: name,
        productStatus: _status,
        productStock: stock,
        realPrice: realPrice,
        discountRate: discountRate,
        startPickup: _startPickup!,
        endPickup: _endPickup!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final previewPrice = _discountedPreview;
    final existingUrl = widget.initialProduct?.photoUrl ?? '';
    final hasPhoto =
        widget.selectedPhotoBytes != null ||
        (widget.selectedPhotoName?.isNotEmpty ?? false) ||
        existingUrl.isNotEmpty;

    final displayPhotoName =
        (widget.selectedPhotoName != null &&
            widget.selectedPhotoName!.isNotEmpty)
        ? widget.selectedPhotoName!
        : _extractFilename(existingUrl);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.figmaCreamSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.figmaBorderDark, width: 1),
      ),
      padding: const EdgeInsets.all(14),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Product Name
            _FieldLabel('Product Name'),
            const SizedBox(height: 5),
            TextFormField(
              controller: _nameController,
              style: _inputTextStyle(),
              decoration: _baseInputDecoration(
                hintText: 'Fill your product name here',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Product name is required.';
                }
                return null;
              },
            ),
            const SizedBox(height: 10),

            // Status & Stock
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _FieldLabel('Status'),
                      const SizedBox(height: 5),
                      DropdownButtonFormField<String>(
                        initialValue: _status,
                        isExpanded: true,
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: AppColors.figmaInkDark,
                        ),
                        style: _inputTextStyle(),
                        dropdownColor: AppColors.figmaWhite,
                        decoration: _baseInputDecoration(),
                        items: const [
                          DropdownMenuItem(
                            value: MerchantProduct.statusAvailable,
                            child: Text('Available'),
                          ),
                          DropdownMenuItem(
                            value: MerchantProduct.statusSoldOut,
                            child: Text('Sold Out'),
                          ),
                          DropdownMenuItem(
                            value: MerchantProduct.statusInactive,
                            child: Text('Inactive'),
                          ),
                        ],
                        onChanged: widget.isSubmitting
                            ? null
                            : (val) {
                                if (val != null) setState(() => _status = val);
                              },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _FieldLabel('Stock'),
                      const SizedBox(height: 5),
                      TextFormField(
                        controller: _stockController,
                        keyboardType: TextInputType.number,
                        style: _inputTextStyle(),
                        decoration: _baseInputDecoration(hintText: 'ex: 10'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Price & Discount
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _FieldLabel('Price'),
                      const SizedBox(height: 5),
                      _AffixNumberBox(
                        controller: _priceController,
                        hintText: 'ex: 15.000',
                        prefixText: 'Rp.',
                        onChanged: (_) => setState(() {}),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _FieldLabel('Discount'),
                      const SizedBox(height: 5),
                      _AffixNumberBox(
                        controller: _discountController,
                        hintText: 'ex: 50',
                        suffixText: '%',
                        onChanged: (_) => setState(() {}),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            if (previewPrice != null) ...[
              const SizedBox(height: 8),
              Text(
                'Discounted price preview: ${formatMerchantRupiah(previewPrice)}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.figmaPinePrimary,
                ),
              ),
            ],
            const SizedBox(height: 10),

            // Start Pickup & End Pickup
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _DateTimePickerField(
                    label: 'Start Pickup',
                    value: _startPickup,
                    onTap: widget.isSubmitting
                        ? null
                        : () => _pickDateTime(isStart: true),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _DateTimePickerField(
                    label: 'End Pickup',
                    value: _endPickup,
                    onTap: widget.isSubmitting
                        ? null
                        : () => _pickDateTime(isStart: false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Photo Upload Dropzone
            _FieldLabel('Photo'),
            const SizedBox(height: 5),
            InkWell(
              onTap: widget.isSubmitting ? null : widget.onPickPhoto,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 132),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: hasPhoto
                      ? AppColors.figmaMintTopBar
                      : AppColors.figmaCreamSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: hasPhoto
                        ? AppColors.figmaAvailableBorder
                        : AppColors.figmaBorderMuted,
                    width: 1,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.selectedPhotoBytes != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(
                          widget.selectedPhotoBytes!,
                          height: 64,
                          width: 64,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.image_outlined,
                            size: 26,
                            color: AppColors.figmaPinePrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                    ] else if (existingUrl.isNotEmpty) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          existingUrl,
                          height: 64,
                          width: 64,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.image_outlined,
                            size: 26,
                            color: AppColors.figmaPinePrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                    ] else
                      Icon(
                        Icons.image_outlined,
                        size: 26,
                        color: hasPhoto
                            ? AppColors.figmaPinePrimary
                            : AppColors.figmaTextMuted,
                      ),
                    const SizedBox(height: 6),
                    Text(
                      hasPhoto
                          ? '${displayPhotoName.isNotEmpty ? '$displayPhotoName\n' : ''}Tap to replace picture (.jpg, .jpeg, .png, .heic)'
                          : 'Upload your product picture here\n(format: .jpg, .jpeg, .png, .heic)',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        height: 15 / 11,
                        fontWeight: hasPhoto
                            ? FontWeight.w500
                            : FontWeight.w400,
                        color: hasPhoto
                            ? AppColors.figmaPinePrimary
                            : AppColors.figmaTextMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (_validationError != null) ...[
              const SizedBox(height: 10),
              Text(
                _validationError!,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.figmaDangerRed,
                ),
              ),
            ],
            const SizedBox(height: 12),

            // Form Actions
            Row(
              children: [
                Expanded(
                  child: MerchantSecondaryButton(
                    label: 'Cancel',
                    onPressed: widget.isSubmitting ? null : widget.onCancel,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: MerchantPrimaryButton(
                    label: widget.saveLabel,
                    isLoading: widget.isSubmitting,
                    onPressed: _handleSubmit,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  TextStyle _inputTextStyle() => const TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.figmaInkDark,
  );

  InputDecoration _baseInputDecoration({String? hintText}) {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: AppColors.figmaBorderMuted, width: 1),
    );
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: AppColors.figmaTextMuted,
      ),
      filled: true,
      fillColor: AppColors.figmaCreamSurface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: border,
      enabledBorder: border,
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: AppColors.figmaPinePrimary, width: 1.3),
      ),
      errorBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: AppColors.figmaDangerRed, width: 1),
      ),
      focusedErrorBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: AppColors.figmaDangerRed, width: 1.3),
      ),
    );
  }

  static String _extractFilename(String url) {
    if (url.isEmpty) return '';
    final uri = Uri.tryParse(url);
    final segments = uri?.pathSegments ?? url.split('/');
    for (var i = segments.length - 1; i >= 0; i--) {
      if (segments[i].isNotEmpty) return segments[i];
    }
    return '';
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;

  const _FieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppColors.figmaInkDark,
      ),
    );
  }
}

class _AffixNumberBox extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final String? prefixText;
  final String? suffixText;
  final ValueChanged<String>? onChanged;

  const _AffixNumberBox({
    required this.controller,
    required this.hintText,
    this.prefixText,
    this.suffixText,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      decoration: BoxDecoration(
        color: AppColors.figmaCreamSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.figmaBorderMuted, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          if (prefixText != null)
            Container(
              width: 38,
              height: double.infinity,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.figmaCreamSurface,
                border: Border(
                  right: BorderSide(
                    color: AppColors.figmaBorderMuted,
                    width: 1,
                  ),
                ),
              ),
              child: Text(
                prefixText!,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.figmaInkDark,
                ),
              ),
            ),
          Expanded(
            child: TextFormField(
              controller: controller,
              keyboardType: TextInputType.number,
              onChanged: onChanged,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.figmaInkDark,
              ),
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: AppColors.figmaTextMuted,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 9,
                ),
              ),
            ),
          ),
          if (suffixText != null)
            Container(
              width: 34,
              height: double.infinity,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.figmaCreamSurface,
                border: Border(
                  left: BorderSide(color: AppColors.figmaBorderMuted, width: 1),
                ),
              ),
              child: Text(
                suffixText!,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.figmaInkDark,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DateTimePickerField extends StatelessWidget {
  final String label;
  final DateTime? value;
  final VoidCallback? onTap;

  const _DateTimePickerField({
    required this.label,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasValue = value != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FieldLabel(label),
        const SizedBox(height: 5),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 38,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              color: AppColors.figmaCreamSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.figmaBorderMuted, width: 1),
            ),
            child: Text(
              hasValue ? formatPickupInputDateTime(value!) : 'dd/mm/yyyy --:--',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: hasValue ? FontWeight.w500 : FontWeight.w400,
                color: hasValue
                    ? AppColors.figmaInkDark
                    : AppColors.figmaTextMuted,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
