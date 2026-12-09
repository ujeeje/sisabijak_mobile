import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../common/widgets/user_profile_avatar.dart';
import '../../authentication/models/auth_user.dart';
import '../../authentication/screens/logout_page.dart';
import '../../authentication/services/auth_service.dart';
import '../../catalog/widgets/product_card.dart';
import '../../consumer_profile/screens/consumer_profile_page.dart';
import '../../merchant_product/widgets/merchant_product_ui.dart';
import '../models/cart_draft.dart';
import '../models/order_preview.dart';
import '../services/order_service.dart';
import '../utils/qr_image_decoder.dart';
import '../widgets/consumer_order_card.dart';
import '../widgets/order_widgets.dart';
import 'payment_page.dart';
import 'qr_scanner_page.dart';

class SimulatorBayarPage extends StatefulWidget {
  final bool preview;
  final List<CartItem> items;
  const SimulatorBayarPage({
    super.key,
    this.preview = OrderPreview.enabled,
    this.items = const [],
  });

  @override
  State<SimulatorBayarPage> createState() => _SimulatorBayarPageState();
}

class _SimulatorBayarPageState extends State<SimulatorBayarPage> {
  String? _paymentToken;
  bool _isSubmitting = false;
  Uint8List? _selectedBytes;
  String? _selectedFileName;
  Map<String, dynamic>? _scanResult;

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: qrUploadExtensions,
      allowCompression: false,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    final bytes = await readPickedFileBytes(file);
    final path = file.path;
    if ((bytes == null || bytes.isEmpty) && (path == null || path.isEmpty)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not read the selected QR file.')),
      );
      return;
    }
    if (!mounted) return;
    setState(() {
      _selectedBytes = bytes;
      _selectedFileName = file.name;
    });
    await _uploadAndScan(filePath: path);
  }

  Future<void> _uploadAndScan({String? filePath}) async {
    if (_selectedBytes == null && (filePath == null || filePath.isEmpty)) {
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      Map<String, dynamic>? res;
      // 1. Decode QR pixels directly on Android/iOS (supports JPG/screenshots from Gallery too).
      final decodedQr = await decodeQrFromImagePath(filePath);
      if (decodedQr != null && decodedQr.isNotEmpty) {
        try {
          res = await OrderService.instance.scanSimulatorPaymentToken(
            decodedQr,
          );
        } on ApiException {
          if (_selectedBytes == null) rethrow;
        }
      }
      // 2. Fallback / primary path on Web & original PNG files with embedded SisaBayar metadata.
      res ??= await OrderService.instance.scanSimulatorPayment(
        _selectedBytes!,
        _selectedFileName ?? 'payment_proof.png',
      );
      if (!mounted) return;
      setState(() {
        _scanResult = res;
        _paymentToken = (res?['payment_token'] ?? '').toString();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text((res['message'] ?? 'QR valid.').toString())),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not read SisaBayarQR image.')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _openQrScanner() async {
    final scanned = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => const QrScannerPage(
          title: 'Scan SisaBayarQR',
          subtitle: "Point the camera at the customer's SisaBayarQR code.",
          uppercase: false,
        ),
      ),
    );
    if (scanned == null || scanned.trim().isEmpty || !mounted) return;
    setState(() {
      _isSubmitting = true;
      _selectedBytes = null;
      _selectedFileName = null;
    });
    try {
      final res = await OrderService.instance.scanSimulatorPaymentToken(
        scanned,
      );
      if (!mounted) return;
      setState(() {
        _scanResult = res;
        _paymentToken = (res['payment_token'] ?? '').toString();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text((res['message'] ?? 'QR valid.').toString())),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not scan SisaBayarQR.')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _confirmPayment() async {
    final token = (_paymentToken ?? '').trim();
    if (token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please upload SisaBayarQR first.')),
      );
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      final res = await OrderService.instance.confirmSimulatorPayment(token);
      if (!mounted) return;
      setState(() {
        _scanResult = res;
        _paymentToken = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text((res['message'] ?? 'Payment successful.').toString()),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayedItems = widget.preview && widget.items.isEmpty
        ? OrderPreview.items()
        : widget.items;
    final total = displayedItems.fold<int>(0, (sum, item) => sum + item.total);
    final quantity = displayedItems.fold<int>(
      0,
      (sum, item) => sum + item.quantity,
    );
    final rawUsername = AuthService.instance.currentUser?.username.trim();
    final username = (rawUsername != null && rawUsername.isNotEmpty)
        ? rawUsername
        : 'Admin';
    final hasReadyScan =
        (_paymentToken != null && _paymentToken!.isNotEmpty) ||
        _scanResult?['payment_status'] == 'paid';

    return OrderScaffold(
      backLabel: 'Back',
      topBar: widget.preview
          ? null
          : MerchantSearchTopBar(
              onLogoutTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LogoutPage()),
              ),
            ),
      onBack: () => orderGoBack(
        context,
        widget.preview ? const PaymentPage(preview: true) : const LogoutPage(),
      ),
      body: OrderBody(
        children: [
          if (!widget.preview) ...[
            ValueListenableBuilder<AuthUser?>(
              valueListenable: AuthService.instance.currentUserNotifier,
              builder: (context, currentUser, _) {
                final liveName =
                    (currentUser?.username.trim().isNotEmpty ?? false)
                    ? currentUser!.username.trim()
                    : username;
                final livePhoto = currentUser?.profilePhotoUrl ?? '';
                return Row(
                  children: [
                    Tooltip(
                      message: 'Open admin profile',
                      child: InkWell(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                const ConsumerProfilePage(isAdmin: true),
                          ),
                        ),
                        borderRadius: BorderRadius.circular(24),
                        child: UserProfileAvatar(
                          displayName: liveName,
                          photoUrl: livePhoto,
                          size: 42,
                          darkVariant: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OrderText(
                        'Hello, $liveName',
                        size: 20,
                        bold: true,
                        color: OrderColors.dark,
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 10),
          ],
          const OrderPageHeading(
            'Payment Simulator',
            'Upload a photo or screenshot of your\npayment proof for this order.',
          ),
          OrderPanel(
            title: 'Payment proof',
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 11),
            titleSpacing: 8,
            children: [
              _UploadArea(onTap: widget.preview ? null : _pickFile),
              const SizedBox(height: 8),
              OrderText(
                _selectedFileName ??
                    (_scanResult != null
                        ? 'Scanned via camera'
                        : 'No file selected'),
                size: 12,
                color: OrderColors.muted,
              ),
              const SizedBox(height: 10),
              OrderButton(
                _isSubmitting ? 'Uploading...' : 'Upload payment proof',
                onPressed: (!widget.preview && !_isSubmitting)
                    ? _pickFile
                    : null,
                minHeight: 40,
                fontSize: 13.5,
              ),
              const SizedBox(height: 8),
              OrderButton(
                'Scan SisaBayarQR',
                icon: Icons.qr_code_scanner,
                outline: true,
                onPressed: (!widget.preview && !_isSubmitting)
                    ? _openQrScanner
                    : null,
                minHeight: 40,
                fontSize: 13.5,
              ),
            ],
          ),
          const SizedBox(height: 12),
          OrderPanel(
            title: 'Order details',
            titleSpacing: 8,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            children: [
              OrderDetailRow(
                'Order ID',
                _scanResult?['order_number']?.toString() ??
                    (widget.preview ? OrderPreview.consumerId : '—'),
                size: 12.5,
              ),
              const OrderDivider(height: 16),
              OrderDetailRow(
                'Product',
                _scanResult != null
                    ? ((_scanResult!['items'] as List? ?? [])
                          .map((e) => e['product_name'])
                          .join(', '))
                    : (displayedItems.isEmpty
                          ? '—'
                          : displayedItems
                                .map((item) => item.product.productName)
                                .join(', ')),
                size: 12.5,
              ),
              const OrderDivider(height: 16),
              OrderDetailRow(
                'Quantity',
                _scanResult != null
                    ? '${(_scanResult!['items'] as List? ?? []).fold<int>(0, (s, e) => s + ((e['quantity'] as num?)?.toInt() ?? 0))}'
                    : (displayedItems.isEmpty ? '—' : '$quantity'),
                size: 12.5,
              ),
              const OrderDivider(height: 16),
              OrderDetailRow(
                'Total',
                _scanResult != null
                    ? formatRupiah((_scanResult!['total'] as num?) ?? 0)
                    : (displayedItems.isEmpty ? '—' : formatRupiah(total)),
                valueColor: OrderColors.dark,
                size: 12.5,
              ),
              const OrderDivider(height: 16),
              OrderDetailRow(
                'Status',
                _scanResult != null
                    ? ConsumerOrderCard.statusLabel(
                        (_scanResult!['payment_status'] ?? '').toString(),
                      )
                    : (widget.preview ? 'Awaiting payment' : '—'),
                size: 12.5,
              ),
              const OrderDivider(height: 16),
              OrderDetailRow(
                'Proof',
                _scanResult != null
                    ? (_selectedFileName ?? 'Scanned via camera')
                    : 'Not uploaded',
                size: 12.5,
              ),
              const OrderDivider(height: 16),
            ],
          ),
          if (!hasReadyScan) ...[
            const SizedBox(height: 14),
            const OrderNotice(
              'Upload or scan SisaBayarQR to enable confirmation.',
            ),
          ],
          if (!widget.preview) ...[
            const SizedBox(height: 14),
            OrderButton(
              _isSubmitting ? 'Confirming...' : 'Confirm payment',
              onPressed:
                  (_paymentToken != null &&
                      _paymentToken!.isNotEmpty &&
                      !_isSubmitting)
                  ? _confirmPayment
                  : null,
            ),
          ],
        ],
      ),
      bottomNavigationBar: null,
    );
  }
}

class _UploadArea extends StatelessWidget {
  final VoidCallback? onTap;
  const _UploadArea({this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    label: 'Choose a payment proof photo.',
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: CustomPaint(
        foregroundPainter: const _DashedOutlinePainter(),
        child: Container(
          decoration: BoxDecoration(
            color: OrderColors.soft,
            borderRadius: BorderRadius.circular(13),
          ),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          constraints: const BoxConstraints(minHeight: 110),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OrderRoundIcon(Icons.file_upload_outlined, size: 34),
              SizedBox(height: 8),
              OrderText(
                'Choose a payment proof photo',
                size: 13.5,
                bold: true,
                align: TextAlign.center,
              ),
              SizedBox(height: 3),
              OrderText(
                'PNG, JPG, or WebP · max 5 MB',
                size: 11,
                color: OrderColors.muted,
                align: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _DashedOutlinePainter extends CustomPainter {
  const _DashedOutlinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final boundary = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.65),
          const Radius.circular(13),
        ),
      );
    final paint = Paint()
      ..color = const Color(0xFF91A98F)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    for (final metric in boundary.computeMetrics()) {
      for (double distance = 0; distance < metric.length; distance += 9) {
        final end = (distance + 5).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedOutlinePainter oldDelegate) => false;
}
