import 'package:flutter/material.dart';

import '../models/order_preview.dart';
import '../widgets/order_widgets.dart';
import 'merchant_orders_page.dart';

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

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _checkCode() {
    if (_formKey.currentState!.validate()) {
      FocusScope.of(context).unfocus();
      setState(() => _previewCode = _code.text.trim().toUpperCase());
    }
  }

  @override
  Widget build(BuildContext context) => OrderScaffold(
    backLabel: 'Back to Incoming Orders',
    onBack: () =>
        orderGoBack(context, MerchantOrdersPage(preview: widget.preview)),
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
              OrderButton('Check code', onPressed: _checkCode),
            ],
          ),
        ),
        const SizedBox(height: 15),
        if (_previewCode == null)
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
            title: 'Code to verify',
            children: [
              SelectableText(
                _previewCode!,
                style: OrderTypography.style(weight: FontWeight.w700, size: 17),
              ),
              const SizedBox(height: 10),
              const OrderText(
                'Valid format. The order, payment status, and store have not been verified.',
                size: 13,
                color: OrderColors.muted,
              ),
              const SizedBox(height: 16),
              const OrderButton('Confirm claim', onPressed: null),
            ],
          ),
          const SizedBox(height: 12),
        ],
        if (!widget.preview || _previewCode != null) ...[
          const SizedBox(height: 12),
          const OrderNotice(
            'Order checks and camera scanning are not available yet. This code will not complete an order.',
          ),
          const SizedBox(height: 10),
          const OrderButton('Open QR scanner', outline: true, onPressed: null),
        ],
      ],
    ),
  );
}
