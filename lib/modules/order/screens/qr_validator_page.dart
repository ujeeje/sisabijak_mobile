import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import '../../authentication/services/auth_service.dart';
import '../../merchant_product/widgets/merchant_product_ui.dart';
import '../models/order_preview.dart';
import '../services/order_service.dart';
import '../widgets/order_widgets.dart';
import 'merchant_orders_page.dart';
import 'qr_scanner_page.dart';

class QrValidatorPage extends StatefulWidget {
  final bool preview;
  const QrValidatorPage({super.key, this.preview = OrderPreview.enabled});

  @override
  State<QrValidatorPage> createState() => _QrValidatorPageState();
}

class _QrValidatorPageState extends State<QrValidatorPage> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  String? _previewCode;
  Map<String, dynamic>? _claimData;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _checkCode() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final code = _code.text.trim().toUpperCase();
    if (widget.preview) {
      setState(() => _previewCode = code);
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _claimData = null;
      _previewCode = code;
    });
    try {
      final data = await OrderService.instance.checkClaimCode(code);
      if (!mounted) return;
      setState(() {
        _claimData = data;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not check the claim code.';
        _isLoading = false;
      });
    }
  }

  Future<void> _openScanner() async {
    final scanned = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const QrScannerPage()),
    );
    if (scanned == null || scanned.trim().isEmpty || !mounted) return;
    _code.text = scanned.trim().toUpperCase();
    await _checkCode();
  }

  String? _extractClaimCodeFromBytesOrName(Uint8List bytes, String filename) {
    final marker = utf8.encode('tEXtSisaBijakClaim\x00');
    final prefixLen = 'SisaBijakClaim\x00'.length;
    for (var i = 4; i <= bytes.length - marker.length; i++) {
      var match = true;
      for (var j = 0; j < marker.length; j++) {
        if (bytes[i + j] != marker[j]) {
          match = false;
          break;
        }
      }
      if (match) {
        final chunkLen =
            (bytes[i - 4] << 24) |
            (bytes[i - 3] << 16) |
            (bytes[i - 2] << 8) |
            bytes[i - 1];
        final dataStart = i + 4;
        final dataEnd = dataStart + chunkLen;
        if (chunkLen > prefixLen && dataEnd <= bytes.length) {
          final rawCode = String.fromCharCodes(
            bytes.sublist(dataStart + prefixLen, dataEnd),
          ).trim().toUpperCase();
          if (RegExp(r'^SBQR-[A-Z0-9-]+$').hasMatch(rawCode)) {
            return rawCode;
          }
        }
      }
    }
    final fromName = RegExp(
      r'SBQR-[A-Z0-9-]+',
    ).firstMatch(filename.toUpperCase());
    return fromName?.group(0);
  }

  Future<void> _uploadQrImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    final bytes = file.bytes;
    if (bytes == null || bytes.isEmpty) {
      setState(() {
        _errorMessage = 'Could not read the selected image file.';
      });
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _claimData = null;
    });
    try {
      final extracted = _extractClaimCodeFromBytesOrName(bytes, file.name);
      final Map<String, dynamic> data = extracted != null
          ? await OrderService.instance.checkClaimCode(extracted)
          : await OrderService.instance.uploadClaimQrImage(bytes, file.name);
      if (!mounted) return;
      final detected =
          (data['claim_code'] ?? extracted ?? '').toString().trim().toUpperCase();
      if (detected.isEmpty) {
        setState(() {
          _errorMessage = 'No valid claim code found in the uploaded QR image.';
          _isLoading = false;
        });
        return;
      }
      _code.text = detected;
      setState(() {
        _previewCode = detected;
        _claimData = data;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not read Claim QR image.';
        _isLoading = false;
      });
    }
  }

  Future<void> _confirmClaim() async {
    if (_previewCode == null) return;
    setState(() => _isLoading = true);
    try {
      final res = await OrderService.instance.confirmClaimCode(_previewCode!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            (res['message'] ?? 'Claim confirmed successfully.').toString(),
          ),
        ),
      );
      orderGoBack(context, MerchantOrdersPage(preview: widget.preview));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not confirm the claim.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => OrderScaffold(
    backLabel: 'Back',
    onBack: () =>
        orderGoBack(context, MerchantOrdersPage(preview: widget.preview)),
    topBar: Container(
      width: double.infinity,
      color: AppColors.figmaMintTopBar,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          InkWell(
            onTap: () => orderGoBack(
              context,
              MerchantOrdersPage(preview: widget.preview),
            ),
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
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SisaBijakBrandMark(size: 30, borderRadius: 8),
              SizedBox(width: 8),
              Text(
                'SisaBijak',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.figmaForestBrand,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
    body: OrderBody(
      children: [
        const OrderPageHeading(
          'Validate Claim QR',
          'Enter the customer claim QR code.',
        ),
        const SizedBox(height: 17),
        Form(
          key: _formKey,
          child: OrderPanel(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            children: [
              const OrderText('Claim code', size: 14.5, bold: true),
              const SizedBox(height: 9),
              TextFormField(
                controller: _code,
                autocorrect: false,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.done,
                style: OrderTypography.style(size: 14),
                decoration: InputDecoration(
                  hintText: 'SBQR-XXXXXXXX',
                  hintStyle: OrderTypography.style(
                    size: 14,
                    color: OrderColors.faint,
                  ),
                  prefixIcon: const Icon(
                    Icons.qr_code,
                    size: 20,
                    color: OrderColors.primary,
                  ),
                  filled: true,
                  fillColor: OrderColors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 13,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: Color(0xFF9BB09A)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(
                      color: OrderColors.primary,
                      width: 1.5,
                    ),
                  ),
                ),
                onFieldSubmitted: (_) => _checkCode(),
                onChanged: (_) => setState(() => _previewCode = null),
                validator: (value) {
                  final code = (value ?? '').trim().toUpperCase();
                  if (code.isEmpty) return 'Enter a customer claim code.';
                  if (!RegExp(r'^SBQR-[A-Z0-9-]+$').hasMatch(code)) {
                    return 'Claim codes must start with SBQR-.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              OrderButton(
                _isLoading ? 'Checking...' : 'Check code',
                onPressed: _isLoading ? null : _checkCode,
              ),
            ],
          ),
        ),
        const SizedBox(height: 15),
        if (_isLoading && _claimData == null)
          const OrderPanel(
            color: OrderColors.soft,
            outlined: true,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(
                  child: CircularProgressIndicator(
                    color: AppColors.figmaPinePrimary,
                  ),
                ),
              ),
            ],
          )
        else if (_errorMessage != null) ...[
          OrderNotice(_errorMessage!),
          const SizedBox(height: 12),
        ] else if (_previewCode == null)
          const OrderPanel(
            color: OrderColors.soft,
            outlined: true,
            children: [
              OrderEmptyState(
                icon: Icons.qr_code_2,
                title: 'Awaiting claim code',
                message: 'Customer and order details will appear once a valid code is found.',
                minHeight: 272,
              ),
            ],
          )
        else ...[
          OrderPanel(
            title: _claimData != null ? 'Order details' : 'Code to verify',
            children: [
              SelectableText(
                _previewCode!,
                style: OrderTypography.style(weight: FontWeight.w700, size: 17),
              ),
              const SizedBox(height: 10),
              if (_claimData != null) ...[
                OrderDetailRow(
                  'Buyer',
                  (_claimData!['buyer_name'] ?? '—').toString(),
                  size: 13,
                ),
                if (_claimData!['items'] is List &&
                    (_claimData!['items'] as List).isNotEmpty) ...[
                  const SizedBox(height: 6),
                  OrderDetailRow(
                    'Item',
                    (_claimData!['items'] as List)
                        .map((e) => (e['product_name'] ?? '').toString())
                        .join(', '),
                    size: 13,
                  ),
                  const SizedBox(height: 6),
                  OrderDetailRow(
                    'Quantity',
                    '${(_claimData!['items'] as List).fold<int>(0, (s, e) => s + ((e['quantity'] as num?)?.toInt() ?? 0))}',
                    size: 13,
                  ),
                ],
                const SizedBox(height: 6),
                OrderDetailRow(
                  'Total',
                  formatMerchantRupiah(
                    (_claimData!['total_price'] as num?) ?? 0,
                  ),
                  size: 13,
                ),
              ] else
                const OrderText(
                  'Valid format. The order, payment status, and store have not been verified.',
                  size: 13,
                  color: OrderColors.muted,
                ),
              const SizedBox(height: 16),
              OrderButton(
                _isLoading ? 'Confirming...' : 'Confirm claim',
                onPressed: (_claimData?['can_claim'] == true && !_isLoading)
                    ? _confirmClaim
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        if (!widget.preview) ...[
          const SizedBox(height: 12),
          OrderButton(
            'Open QR scanner',
            icon: Icons.qr_code_scanner,
            outline: true,
            onPressed: _isLoading ? null : _openScanner,
          ),
          const SizedBox(height: 10),
          OrderButton(
            'Upload QR image',
            icon: Icons.upload_file_outlined,
            outline: true,
            onPressed: _isLoading ? null : _uploadQrImage,
          ),
        ],
      ],
    ),
  );
}
