import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../authentication/widgets/auth_ui_components.dart';
import '../../catalog/widgets/product_card.dart';
import '../models/cart_draft.dart';
import '../models/order_preview.dart';
import '../services/order_service.dart';
import '../utils/qr_downloader.dart';
import '../widgets/order_widgets.dart';
import 'cart_page.dart';
import 'my_orders_page.dart';
import 'simulator_bayar_page.dart';

class PaymentPage extends StatefulWidget {
  final List<CartItem> items;
  final int? orderId;
  final Map<String, dynamic>? paymentData;
  final bool preview;

  const PaymentPage({
    super.key,
    this.items = const [],
    this.orderId,
    this.paymentData,
    this.preview = OrderPreview.enabled,
  });

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  Map<String, dynamic>? _paymentData;
  bool _isLoading = false;
  String? _errorMessage;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _paymentData = widget.paymentData;
    if (!widget.preview && widget.orderId != null) {
      if (_paymentData == null) {
        _loadPayment();
      } else {
        _startPolling();
      }
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadPayment() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final data = await OrderService.instance.fetchPayment(widget.orderId!);
      if (!mounted) return;
      setState(() {
        _paymentData = data;
        _isLoading = false;
      });
      _startPolling();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    if (widget.orderId == null) return;
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) async {
      try {
        final status = await OrderService.instance.fetchPaymentStatus(
          widget.orderId!,
        );
        if (!mounted) return;
        if (status == 'paid' || status == 'completed') {
          _pollTimer?.cancel();
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => const MyOrdersPage(preview: false),
            ),
          );
        } else if (status == 'expired') {
          _pollTimer?.cancel();
          setState(() => _errorMessage = 'The payment window has expired.');
        }
      } catch (_) {}
    });
  }

  @override
  Widget build(BuildContext context) {
    final displayItems = widget.preview && widget.items.isEmpty
        ? OrderPreview.items()
        : widget.items;
    final total =
        (_paymentData?['total'] as num?)?.toInt() ??
        displayItems.fold<int>(0, (sum, item) => sum + item.total);
    final qrDataUri = _paymentData?['payment_qr_image']?.toString();
    final paymentRef =
        _paymentData?['payment_reference']?.toString() ??
        (widget.preview ? OrderPreview.paymentReference : '—');

    return OrderScaffold(
      backLabel: 'Back',
      onBack: () =>
          orderGoBack(context, CartPage(preview: widget.preview)),
      topBar: AuthTopBar(
        backLabel: '← Back',
        onBackPressed: () =>
            orderGoBack(context, CartPage(preview: widget.preview)),
      ),
      body: OrderBody(
        children: [
          OrderPageHeading(
            'Payment',
            widget.preview || _paymentData != null
                ? 'Pay within 15 minutes to\nsecure your order.'
                : 'One payment for all items in a single checkout.',
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_errorMessage != null)
            OrderNotice(_errorMessage!)
          else if (widget.preview || _paymentData != null) ...[
            _PaymentStatus(
              deadlineIso: widget.preview
                  ? null
                  : _paymentData?['payment_deadline']?.toString(),
              preview: widget.preview,
            ),
            const SizedBox(height: 12),
            _PaymentQrCard(
              total: total,
              qrDataUri: qrDataUri,
              paymentReference: paymentRef,
              preview: widget.preview,
            ),
            const SizedBox(height: 12),
            const _PaymentInstructions(),
            const SizedBox(height: 14),
            if (widget.preview)
              OrderButton(
                'Upload payment proof',
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        SimulatorBayarPage(preview: true, items: displayItems),
                  ),
                ),
                trailingIcon: Icons.chevron_right,
              )
            else
              OrderButton(
                'View my orders',
                outline: true,
                onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const MyOrdersPage(preview: false),
                  ),
                ),
              ),
          ] else ...[
            const OrderNotice(
              'No active payment found. Please checkout from your cart.',
            ),
            const SizedBox(height: 12),
            OrderButton(
              'Back to cart',
              outline: true,
              onPressed: () => orderGoBack(
                context,
                CartPage(preview: widget.preview),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PaymentStatus extends StatefulWidget {
  final String? deadlineIso;
  final bool preview;
  const _PaymentStatus({this.deadlineIso, this.preview = false});

  @override
  State<_PaymentStatus> createState() => _PaymentStatusState();
}

class _PaymentStatusState extends State<_PaymentStatus> {
  Timer? _timer;
  Duration? _remaining;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant _PaymentStatus oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.deadlineIso != widget.deadlineIso) {
      _startTimer();
    }
  }

  void _startTimer() {
    _timer?.cancel();
    final deadline = widget.deadlineIso != null
        ? DateTime.tryParse(widget.deadlineIso!)?.toLocal()
        : null;
    if (deadline == null) {
      _remaining = null;
      return;
    }
    void tick() {
      final diff = deadline.difference(DateTime.now());
      if (!mounted) return;
      setState(() {
        _remaining = diff.isNegative ? Duration.zero : diff;
      });
      if (diff.isNegative) _timer?.cancel();
    }

    tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatRemaining() {
    if (_remaining == null) return widget.preview ? '14:56' : '--:--';
    final mins = _remaining!.inMinutes.toString().padLeft(2, '0');
    final secs = (_remaining!.inSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) => OrderPanel(
    gradient: OrderColors.gentle,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    children: [
      Row(
        children: [
          const OrderRoundIcon(Icons.schedule, background: OrderColors.white),
          const SizedBox(width: 9),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                OrderText(
                  'Awaiting payment',
                  size: 13,
                  bold: true,
                  color: OrderColors.dark,
                  height: 1.2,
                ),
                SizedBox(height: 3),
                OrderText(
                  'Pay before the time runs out.',
                  size: 10.5,
                  color: OrderColors.primary,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              OrderText(
                _formatRemaining(),
                size: 24,
                bold: true,
                color: OrderColors.dark,
                height: 1.15,
              ),
              OrderText(
                _remaining == null && widget.preview
                    ? 'Sample time'
                    : 'Remaining',
                size: 10.5,
                color: OrderColors.primary,
                height: 1.2,
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

class _PaymentQrCard extends StatelessWidget {
  final int total;
  final String? qrDataUri;
  final String paymentReference;
  final bool preview;

  const _PaymentQrCard({
    required this.total,
    this.qrDataUri,
    this.paymentReference = OrderPreview.paymentReference,
    this.preview = false,
  });

  Widget _buildQrImage() {
    if (qrDataUri != null && qrDataUri!.contains(',')) {
      try {
        final bytes = base64Decode(qrDataUri!.split(',').last);
        return Image.memory(
          bytes,
          width: 170,
          height: 170,
          filterQuality: FilterQuality.none,
        );
      } catch (_) {}
    }
    if (preview) {
      return Image.asset(
        OrderPreview.paymentQrAsset,
        width: 170,
        height: 170,
        filterQuality: FilterQuality.none,
        semanticLabel: 'Sample QR for design preview',
      );
    }
    return Container(
      width: 170,
      height: 170,
      decoration: BoxDecoration(
        color: OrderColors.soft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: OrderColors.border),
      ),
      alignment: Alignment.center,
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.qr_code_2, size: 42, color: OrderColors.muted),
          SizedBox(height: 6),
          OrderText('QR unavailable', size: 11.5, color: OrderColors.muted),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => OrderPanel(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
    children: [
      const OrderText(
        'SisaBayarQR',
        size: 21,
        bold: true,
        color: OrderColors.dark,
        align: TextAlign.center,
        height: 1.15,
      ),
      const SizedBox(height: 6),
      Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: _buildQrImage(),
        ),
      ),
      const SizedBox(height: 6),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 6,
        children: [
          const OrderText(
            'Payment QR ID',
            size: 10.5,
            color: OrderColors.muted,
            height: 1.2,
          ),
          if (preview)
            const OrderText(
              'Sample QR · not for payment',
              size: 10,
              color: OrderColors.muted,
              height: 1.2,
            ),
        ],
      ),
      const SizedBox(height: 2),
      OrderText(
        paymentReference,
        size: 14,
        bold: true,
        align: TextAlign.center,
        height: 1.15,
      ),
      const OrderDivider(height: 12),
      Row(
        children: [
          const Expanded(
            child: OrderText('Total payment', size: 13.5, bold: true),
          ),
          Expanded(
            child: OrderText(
              formatRupiah(total),
              size: 24,
              bold: true,
              color: OrderColors.dark,
              align: TextAlign.end,
              height: 1.15,
            ),
          ),
        ],
      ),
      const SizedBox(height: 6),
      OrderButton(
        'Download SisaBayarQR',
        outline: true,
        onPressed: preview
            ? null
            : () async {
                final messenger = ScaffoldMessenger.of(context);
                if (qrDataUri != null && qrDataUri!.contains(',')) {
                  try {
                    final bytes = base64Decode(qrDataUri!.split(',').last);
                    final status = await downloadQrBytes(
                      bytes,
                      '$paymentReference.png',
                    );
                    if (status == QrDownloadStatus.saved) {
                      messenger
                        ..removeCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text('Downloaded $paymentReference.png'),
                          ),
                        );
                      return;
                    }
                    if (status == QrDownloadStatus.cancelled) {
                      return;
                    }
                  } catch (_) {}
                }
                await Clipboard.setData(ClipboardData(text: paymentReference));
                messenger
                  ..removeCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text('Payment QR ID copied to clipboard.'),
                    ),
                  );
              },
        minHeight: 34,
        fontSize: 12.5,
      ),
    ],
  );
}

class _PaymentInstructions extends StatelessWidget {
  const _PaymentInstructions();

  @override
  Widget build(BuildContext context) {
    const steps = [
      'Pay using SisaBayarQR.',
      'Prepare a photo of your payment proof.',
      'Upload proof to the simulator, then confirm.',
    ];
    return OrderPanel(
      title: 'How to pay',
      color: OrderColors.soft,
      outlined: true,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      titleSpacing: 8,
      children: [
        for (int i = 0; i < steps.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == steps.length - 1 ? 0 : 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 21,
                  height: 21,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: OrderColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: OrderText(
                    '${i + 1}',
                    size: 12,
                    bold: true,
                    color: OrderColors.white,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(child: OrderText(steps[i], size: 12)),
              ],
            ),
          ),
      ],
    );
  }
}
