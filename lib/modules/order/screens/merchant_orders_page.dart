import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import '../../../common/utils/tab_slide_route.dart';
import '../../../common/widgets/merchant_bottom_nav.dart';
import '../../authentication/screens/logout_page.dart';
import '../../authentication/services/auth_service.dart';
import '../../landing/screens/home_merchant_page.dart';
import '../../catalog/widgets/product_card.dart';
import '../../merchant_product/screens/my_products_page.dart';
import '../../merchant_product/widgets/merchant_product_ui.dart';
import '../models/order_preview.dart';
import '../services/order_service.dart';
import '../utils/qr_image_decoder.dart';
import '../widgets/order_widgets.dart';
import 'qr_scanner_page.dart';

class MerchantOrdersPage extends StatefulWidget {
  final bool preview;
  final bool embeddedInShell;
  const MerchantOrdersPage({
    super.key,
    this.preview = OrderPreview.enabled,
    this.embeddedInShell = false,
  });

  @override
  State<MerchantOrdersPage> createState() => _MerchantOrdersPageState();
}

class _MerchantOrdersPageState extends State<MerchantOrdersPage> {
  final _claimCodeController = TextEditingController();
  final _historySearchController = TextEditingController();
  int _tabIndex = 0;
  bool _isLoading = false;
  bool _isChecking = false;
  bool _isClaiming = false;
  bool _isWithdrawing = false;
  String? _errorMessage;
  String? _claimError;
  int _balance = 0;
  List<Map<String, dynamic>> _incomingOrders = [];
  List<Map<String, dynamic>> _historyOrders = [];
  Map<String, dynamic>? _checkedClaim;

  @override
  void initState() {
    super.initState();
    if (!widget.preview) {
      _loadOrders();
    }
  }

  @override
  void dispose() {
    _claimCodeController.dispose();
    _historySearchController.dispose();
    super.dispose();
  }

  Future<void> _loadOrders() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final data = await OrderService.instance.fetchMerchantOrders();
      if (!mounted) return;
      final incoming = (data['incoming_orders'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      final history = (data['history_orders'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      setState(() {
        _balance = (data['balance'] as num?)?.toInt() ?? 0;
        _incomingOrders = incoming;
        _historyOrders = history;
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
        _errorMessage = 'Could not load merchant orders.';
        _isLoading = false;
      });
    }
  }

  Future<void> _submitClaimCode() async {
    final code = _claimCodeController.text.trim().toUpperCase();
    if (code.isEmpty) {
      setState(() => _claimError = 'Enter a customer claim code.');
      return;
    }
    if (!RegExp(r'^SBQR-[A-Z0-9-]+$').hasMatch(code)) {
      setState(() => _claimError = 'Claim codes must start with SBQR-.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _isChecking = true;
      _claimError = null;
      _checkedClaim = null;
    });
    try {
      final res = await OrderService.instance.checkClaimCode(code);
      if (!mounted) return;
      setState(() {
        _checkedClaim = res;
        _isChecking = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _claimError = e.message;
        _isChecking = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _claimError = 'Could not verify claim code.';
        _isChecking = false;
      });
    }
  }

  Future<void> _confirmClaim(String code) async {
    setState(() => _isClaiming = true);
    try {
      await OrderService.instance.confirmClaimCode(code);
      if (!mounted) return;
      setState(() {
        _isClaiming = false;
        _checkedClaim = null;
        _claimCodeController.clear();
      });
      await _loadOrders();
      if (!mounted) return;
      await _showClaimSuccessDialog();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isClaiming = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _isClaiming = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Failed to confirm claim.')));
    }
  }

  Future<void> _showClaimSuccessDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        backgroundColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: AppColors.figmaMintTopBar,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check,
                  color: AppColors.figmaPinePrimary,
                  size: 26,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Claim Success',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.figmaForestBrand,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Order claimed successfully.\nView the details in your order history.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppColors.figmaTextMuted),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 42,
                child: FilledButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    setState(() => _tabIndex = 1);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.figmaPinePrimary,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text(
                    'Check History',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showHistoryOrderDetailDialog(Map<String, dynamic> order) async {
    final code = (order['claim_qr_code'] ?? order['order_number'] ?? '—')
        .toString();
    final orderNumber = (order['order_number'] ?? '').toString().trim();
    final buyer = (order['buyer_name'] ?? '—').toString();
    final item = (order['product_name'] ?? '—').toString();
    final quantity = '${order['quantity'] ?? '—'}';
    final totalPrice = formatMerchantRupiah(
      (order['total_price'] as num?) ?? 0,
    );
    final claimDate = _formatDate(order['created_at']?.toString());

    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        backgroundColor: Colors.white,
        clipBehavior: Clip.antiAlias,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: AppColors.figmaSageCard,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Text(
                  'Order Details: $code',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.figmaForestBrand,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (orderNumber.isNotEmpty) ...[
                      OrderDetailRow('Order Number', orderNumber, size: 13),
                      const SizedBox(height: 8),
                    ],
                    const OrderDetailRow(
                      'Status',
                      'Success',
                      valueColor: AppColors.figmaPinePrimary,
                      size: 13,
                    ),
                    const SizedBox(height: 8),
                    OrderDetailRow('Buyers', buyer, size: 13),
                    const SizedBox(height: 8),
                    OrderDetailRow('Item', item, size: 13),
                    const SizedBox(height: 8),
                    OrderDetailRow('Quantity', quantity, size: 13),
                    const SizedBox(height: 8),
                    OrderDetailRow('Total Price', totalPrice, size: 13),
                    const SizedBox(height: 8),
                    OrderDetailRow('Claim Date', claimDate, size: 13),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 40,
                      child: FilledButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.figmaPinePrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Close',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return iso;
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}, $hh.$mm';
  }

  Future<void> _withdraw() async {
    setState(() => _isWithdrawing = true);
    try {
      final res = await OrderService.instance.withdraw();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text((res['message'] ?? 'Balance withdrawn.').toString()),
        ),
      );
      _loadOrders();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _isWithdrawing = false);
    }
  }

  Future<void> _scanQrDirect(BuildContext context) async {
    final scanned = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const QrScannerPage()),
    );
    if (scanned == null || scanned.trim().isEmpty || !mounted) return;
    _claimCodeController.text = scanned.trim().toUpperCase();
    await _submitClaimCode();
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
    final fromName = RegExp(r'SBQR-[A-Z0-9-]+')
        .firstMatch(filename.toUpperCase());
    return fromName?.group(0);
  }

  Future<void> _uploadQrClaim() async {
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
      setState(() => _claimError = 'Could not read the selected image file.');
      return;
    }
    if (!mounted) return;
    setState(() {
      _isChecking = true;
      _claimError = null;
      _checkedClaim = null;
    });
    try {
      String? extracted = bytes != null
          ? _extractClaimCodeFromBytesOrName(bytes, file.name)
          : null;
      if (extracted == null) {
        final decodedQr = await decodeQrFromImagePath(path);
        if (decodedQr != null) {
          final normalized = decodedQr.trim().toUpperCase();
          final match = RegExp(r'SBQR-[A-Z0-9-]+').firstMatch(normalized);
          extracted = match?.group(0);
        }
      }
      final Map<String, dynamic> data = extracted != null
          ? await OrderService.instance.checkClaimCode(extracted)
          : await OrderService.instance.uploadClaimQrImage(
              bytes ?? Uint8List(0),
              file.name,
            );
      if (!mounted) return;
      final detected = (data['claim_code'] ?? extracted ?? '')
          .toString()
          .trim()
          .toUpperCase();
      if (detected.isEmpty) {
        setState(() {
          _claimError = 'No valid claim code found in the uploaded QR image.';
          _isChecking = false;
        });
        return;
      }
      _claimCodeController.text = detected;
      setState(() {
        _checkedClaim = data;
        _isChecking = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _claimError = e.message;
        _isChecking = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _claimError = 'Could not read Claim QR image.';
        _isChecking = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embeddedInShell && !widget.preview) {
      final theme = Theme.of(context);
      return Theme(
        data: theme.copyWith(
          scaffoldBackgroundColor: OrderColors.white,
          primaryColor: OrderColors.primary,
          colorScheme: theme.colorScheme.copyWith(
            primary: OrderColors.primary,
            onPrimary: OrderColors.white,
            surface: OrderColors.white,
            onSurface: OrderColors.ink,
          ),
          textTheme: theme.textTheme.apply(
            bodyColor: OrderColors.ink,
            displayColor: OrderColors.ink,
          ),
        ),
        child: ColoredBox(
          color: OrderColors.white,
          child: _buildFigmaMerchantBody(context),
        ),
      );
    }

    const heading = OrderPageHeading(
      'Incoming Orders',
      'Manage orders and validate QR codes at pickup.',
    );
    return DefaultTabController(
      length: 2,
      child: OrderScaffold(
        onBack: () => orderGoBack(context, const MyProductsPage()),
        topBar: widget.preview
            ? null
            : MerchantSearchTopBar(
                onLogoutTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LogoutPage()),
                ),
              ),
        body: widget.preview
            ? OrderBody(
                children: [
                  heading,
                  const SizedBox(height: 4),
                  const _BalanceCard(),
                  const SizedBox(height: 12),
                  _OrderListHeading(onInput: () {}),
                  const SizedBox(height: 8),
                  _PreviewIncomingOrder(onOpen: () {}),
                  const SizedBox(height: 12),
                  _PreviewOrderDetail(onValidate: () {}),
                  const SizedBox(height: 10),
                  const OrderText(
                    'Design preview · sample order data.',
                    align: TextAlign.center,
                    size: 11,
                    color: OrderColors.muted,
                  ),
                ],
              )
            : _buildFigmaMerchantBody(context),
        bottomNavigationBar: widget.preview
            ? null
            : MerchantBottomNav(
                currentIndex: 2,
                onTap: (index) {
                  if (index == 2 || index < 0 || index > 3) return;
                  Navigator.pushReplacement(
                    context,
                    buildBottomTabSlideRoute(
                      page: HomeMerchantPage(initialIndex: index),
                      fromIndex: 2,
                      toIndex: index,
                    ),
                  );
                },
              ),
      ),
    );
  }

  Widget _buildFigmaMerchantBody(BuildContext context) {
    final rawUsername = AuthService.instance.currentUser?.username.trim();
    final username = (rawUsername != null && rawUsername.isNotEmpty)
        ? rawUsername
        : 'Merchant';

    return RefreshIndicator(
      color: AppColors.figmaPinePrimary,
      onRefresh: _loadOrders,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Hello, $username',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.figmaForestBrand,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              height: 40,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: const Color(0xFFEEEEEE),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [_segmentTab('Claim', 0), _segmentTab('History', 1)],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _tabIndex == 0
                  ? Container(
                      decoration: BoxDecoration(
                        color: AppColors.figmaCreamSurface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppColors.figmaBorderDark,
                          width: 1,
                        ),
                      ),
                      padding: const EdgeInsets.all(14),
                      child: _buildClaimTab(context),
                    )
                  : _buildHistoryTab(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _segmentTab(String label, int index) {
    final selected = _tabIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tabIndex = index),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: Colors.black,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildClaimTab(BuildContext context) {
    final activeOrder = _checkedClaim;
    final activeCode = (activeOrder?['claim_code'] ?? '').toString();
    final canClaim =
        activeOrder != null &&
        activeOrder['can_claim'] == true &&
        activeCode.isNotEmpty;

    String itemName = '—';
    String qtyText = '—';
    if (activeOrder != null && activeOrder['items'] is List) {
      final items = activeOrder['items'] as List;
      if (items.isNotEmpty) {
        itemName = items
            .map((e) => (e['product_name'] ?? '').toString())
            .join(', ');
        final totalQty = items.fold<int>(
          0,
          (sum, e) => sum + ((e['quantity'] as num?)?.toInt() ?? 0),
        );
        qtyText = '$totalQty';
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Input Claim Code',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 40,
                        child: TextField(
                          controller: _claimCodeController,
                          textCapitalization: TextCapitalization.characters,
                          style: const TextStyle(fontSize: 13),
                          onSubmitted: (_) => _submitClaimCode(),
                          decoration: InputDecoration(
                            hintText: 'SBQR-XXXXXXXX',
                            hintStyle: const TextStyle(
                              fontSize: 12,
                              color: AppColors.figmaTextMuted,
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: AppColors.figmaBorderDark,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: Color(0xFFC8D0C8),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 40,
                      child: FilledButton(
                        onPressed: _isChecking ? null : _submitClaimCode,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.figmaPinePrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                        ),
                        child: Text(
                          _isChecking ? '...' : 'Submit',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_claimError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _claimError!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.figmaDangerRed,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                if (_isLoading)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.figmaPinePrimary,
                      ),
                    ),
                  )
                else if (_errorMessage != null)
                  OrderNotice(_errorMessage!)
                else ...[
                  _buildOrderDetailsCard(
                    code: activeCode.isNotEmpty ? activeCode : '—',
                    orderNumber: (activeOrder?['order_number'] ?? '')
                        .toString()
                        .trim(),
                    statusText: activeOrder == null
                        ? null
                        : (canClaim
                              ? 'Ready to claim'
                              : 'Already claimed / unavailable'),
                    statusHighlight: canClaim,
                    buyer: activeOrder != null
                        ? (activeOrder['buyer_name'] ?? '—').toString()
                        : '—',
                    item: itemName,
                    quantity: qtyText,
                    totalPrice: activeOrder != null
                        ? formatMerchantRupiah(
                            (activeOrder['total_price'] as num?) ?? 0,
                          )
                        : '—',
                    pickupDeadline:
                        (activeOrder?['pickup_deadline'] ?? '')
                            .toString()
                            .isNotEmpty
                        ? _formatDate(
                            activeOrder!['pickup_deadline'].toString(),
                          )
                        : null,
                    trailingAction: Align(
                      alignment: Alignment.centerRight,
                      child: SizedBox(
                        height: 36,
                        child: FilledButton(
                          onPressed: (canClaim && !_isClaiming)
                              ? () => _confirmClaim(activeCode)
                              : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.figmaPinePrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                          ),
                          child: Text(
                            _isClaiming ? 'Claiming...' : 'Claim',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_incomingOrders.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(
                      'Incoming Orders (${_incomingOrders.length})',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final incoming in _incomingOrders) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFDCE4DC)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${incoming['product_name']} (${incoming['quantity']})',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.black,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${incoming['order_number'] ?? '—'} · ${incoming['buyer_name'] ?? '-'}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.figmaTextMuted,
                                    ),
                                  ),
                                  if ((incoming['pickup_deadline'] ?? '')
                                      .toString()
                                      .isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      'Pickup by ${_formatDate(incoming['pickup_deadline'].toString())}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        color: AppColors.figmaTextMuted,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  formatMerchantRupiah(
                                    (incoming['total_price'] as num?) ?? 0,
                                  ),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black,
                                  ),
                                ),
                                const Text(
                                  'Ready to claim',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.figmaPinePrimary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 44,
          child: FilledButton.icon(
            onPressed: _isChecking ? null : () => _scanQrDirect(context),
            icon: const Icon(Icons.qr_code_scanner, size: 18),
            label: const Text(
              'Scan QR Claim',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.figmaPinePrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 44,
          child: OutlinedButton.icon(
            onPressed: _isChecking ? null : _uploadQrClaim,
            icon: const Icon(Icons.upload_file_outlined, size: 18),
            label: const Text(
              'Upload QR Claim',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.figmaPinePrimary,
              backgroundColor: Colors.white,
              side: const BorderSide(color: AppColors.figmaPinePrimary),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryTab(BuildContext context) {
    final query = _historySearchController.text.trim().toLowerCase();
    final filtered = _historyOrders.where((o) {
      if (query.isEmpty) return true;
      return [
        o['product_name'],
        o['buyer_name'],
        o['claim_qr_code'],
        o['order_number'],
      ].any((v) => (v?.toString() ?? '').toLowerCase().contains(query));
    }).toList();

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'My Balance:',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFC8D0C8)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    formatMerchantRupiah(_balance),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                    ),
                  ),
                ),
                SizedBox(
                  height: 32,
                  child: FilledButton(
                    onPressed: (_balance > 0 && !_isWithdrawing)
                        ? _withdraw
                        : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.figmaPinePrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    child: Text(
                      _isWithdrawing ? '...' : 'Disburse',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: AppColors.figmaCreamSurface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.figmaBorderDark, width: 1),
            ),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Orders History',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppColors.figmaPinePrimary,
                    borderRadius: BorderRadius.circular(10),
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
                          controller: _historySearchController,
                          onChanged: (_) => setState(() {}),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white,
                          ),
                          cursorColor: Colors.white,
                          decoration: const InputDecoration(
                            hintText: 'Search orders history here',
                            hintStyle: TextStyle(
                              fontSize: 12,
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
                const SizedBox(height: 10),
                if (filtered.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFDCE4DC)),
                    ),
                    child: const Text(
                      'No claim history yet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.figmaTextMuted,
                      ),
                    ),
                  )
                else
                  for (final o in filtered) ...[
                    InkWell(
                      onTap: () => _showHistoryOrderDetailDialog(o),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFDCE4DC),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${o['product_name']} (${o['quantity']})',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.black,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${o['claim_qr_code'] ?? o['order_number']} · ${o['buyer_name'] ?? '-'}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.figmaTextMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  formatMerchantRupiah(
                                    (o['total_price'] as num?) ?? 0,
                                  ),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black,
                                  ),
                                ),
                                const Text(
                                  'Status: Success',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.figmaPinePrimary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.chevron_right,
                              size: 18,
                              color: AppColors.figmaTextMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderDetailsCard({
    required String code,
    String? orderNumber,
    String? statusText,
    bool statusHighlight = false,
    required String buyer,
    required String item,
    required String quantity,
    required String totalPrice,
    String? pickupDeadline,
    String? claimDate,
    Widget? trailingAction,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFC8D0C8)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: AppColors.figmaSageCard,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Text(
              'Order Details: $code',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.figmaForestBrand,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                if (orderNumber != null && orderNumber.isNotEmpty) ...[
                  OrderDetailRow('Order Number', orderNumber, size: 12.5),
                  const SizedBox(height: 6),
                ],
                if (statusText != null && statusText.isNotEmpty) ...[
                  OrderDetailRow(
                    'Status',
                    statusText,
                    valueColor: statusHighlight
                        ? AppColors.figmaPinePrimary
                        : AppColors.figmaTextMuted,
                    size: 12.5,
                  ),
                  const SizedBox(height: 6),
                ],
                OrderDetailRow('Buyers', buyer, size: 12.5),
                const SizedBox(height: 6),
                OrderDetailRow('Item', item, size: 12.5),
                const SizedBox(height: 6),
                OrderDetailRow('Quantity', quantity, size: 12.5),
                const SizedBox(height: 6),
                OrderDetailRow('Total Price', totalPrice, size: 12.5),
                if (pickupDeadline != null) ...[
                  const SizedBox(height: 6),
                  OrderDetailRow('Pickup Deadline', pickupDeadline, size: 12.5),
                ],
                if (claimDate != null) ...[
                  const SizedBox(height: 6),
                  OrderDetailRow('Claim Date', claimDate, size: 12.5),
                ],
                if (trailingAction != null) ...[
                  const SizedBox(height: 12),
                  trailingAction,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard();

  @override
  Widget build(BuildContext context) => OrderPanel(
    gradient: OrderColors.balance,
    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
    children: [
      Row(
        children: [
          const OrderRoundIcon(
            Icons.account_balance_wallet_outlined,
            size: 38,
            background: OrderColors.white,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const OrderText(
                  'Available balance',
                  size: 12,
                  color: OrderColors.dark,
                ),
                const SizedBox(height: 2),
                OrderText(
                  formatRupiah(0),
                  size: 22,
                  bold: true,
                  color: OrderColors.dark,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const SizedBox(
            width: 83,
            child: OrderButton(
              'Withdraw',
              onPressed: null,
              minHeight: 34,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    ],
  );
}

class _OrderListHeading extends StatelessWidget {
  final VoidCallback onInput;
  const _OrderListHeading({required this.onInput});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Expanded(
        child: OrderText(
          'Order list',
          size: 17,
          bold: true,
          color: OrderColors.dark,
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: onInput,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              foregroundColor: OrderColors.primary,
            ),
            child: const OrderText(
              'Enter claim code',
              size: 12.5,
              bold: true,
              color: OrderColors.primary,
              align: TextAlign.end,
            ),
          ),
        ),
      ),
    ],
  );
}

class _PreviewIncomingOrder extends StatelessWidget {
  final VoidCallback onOpen;
  const _PreviewIncomingOrder({required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final item = OrderPreview.items().single;
    return Material(
      color: OrderColors.soft,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: const BorderSide(color: Color(0xFF89A989), width: 1.2),
      ),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(15),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Expanded(
                    child: OrderText(
                      OrderPreview.merchantId,
                      size: 14,
                      bold: true,
                    ),
                  ),
                  OrderBadge('Ready for pickup'),
                ],
              ),
              const SizedBox(height: 3),
              const OrderText(
                OrderPreview.buyerName,
                size: 13,
                bold: true,
                height: 1.18,
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: OrderText(
                      '${item.product.productName} (${item.quantity})',
                      size: 12,
                      color: OrderColors.muted,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    flex: 2,
                    child: OrderText(
                      formatRupiah(item.total),
                      size: 15,
                      bold: true,
                      color: OrderColors.dark,
                      align: TextAlign.end,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(width: 5),
                  const Icon(
                    Icons.chevron_right,
                    color: OrderColors.primary,
                    size: 18,
                  ),
                ],
              ),
              const SizedBox(height: 2),
              const OrderText(
                '14:52',
                size: 10.5,
                color: OrderColors.muted,
                height: 1.15,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewOrderDetail extends StatelessWidget {
  final VoidCallback onValidate;
  const _PreviewOrderDetail({required this.onValidate});

  @override
  Widget build(BuildContext context) {
    final item = OrderPreview.items().single;
    return OrderPanel(
      title: 'Order details',
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 14),
      trailing: const OrderBadge('Ready for pickup'),
      titleSpacing: 4,
      children: [
        const OrderText(OrderPreview.merchantId, size: 12.5, bold: true),
        const SizedBox(height: 12),
        const OrderDetailRow(
          'Customer name',
          OrderPreview.buyerName,
          size: 12.5,
        ),
        const SizedBox(height: 8),
        OrderDetailRow('Item', item.product.productName, size: 12.5),
        const SizedBox(height: 8),
        OrderDetailRow('Quantity', '${item.quantity}', size: 12.5),
        const SizedBox(height: 8),
        OrderDetailRow('Total payment', formatRupiah(item.total), size: 12.5),
        const SizedBox(height: 8),
        const OrderDetailRow(
          'Pickup deadline',
          OrderPreview.merchantDeadline,
          size: 12.5,
        ),
        const OrderDivider(height: 24),
        const OrderText(
          'Validate Claim QR',
          size: 15,
          bold: true,
          color: OrderColors.dark,
        ),
        const SizedBox(height: 10),
        Material(
          color: OrderColors.white,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onValidate,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.all(9),
              child: Center(
                child: Image.asset(
                  OrderPreview.claimQrAsset,
                  width: 100,
                  height: 100,
                  filterQuality: FilterQuality.none,
                  semanticLabel: 'Sample claim QR, open code verification',
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        const OrderText(
          'Tap the sample QR to validate the claim.',
          align: TextAlign.center,
          size: 11.7,
          color: OrderColors.muted,
        ),
      ],
    );
  }
}
