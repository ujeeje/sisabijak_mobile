import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import '../../../common/widgets/merchant_bottom_nav.dart';
import '../models/merchant_product.dart';
import '../services/merchant_product_service.dart';
import '../widgets/merchant_product_form.dart';
import 'my_products_page.dart';

class EditProductPage extends StatefulWidget {
  final MerchantProduct product;

  const EditProductPage({super.key, required this.product});

  @override
  State<EditProductPage> createState() => _EditProductPageState();
}

class _EditProductPageState extends State<EditProductPage> {
  bool _isSubmitting = false;

  Future<void> _handleSubmit(MerchantProductFormResult data) async {
    setState(() => _isSubmitting = true);
    try {
      await MerchantProductService.instance.updateProduct(
        productId: widget.product.productId,
        productName: data.productName,
        productStock: data.productStock,
        productStatus: data.productStatus,
        realPrice: data.realPrice,
        discountRate: data.discountRate,
        startPickup: data.startPickup,
        endPickup: data.endPickup,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product changes saved successfully.'),
          backgroundColor: AppColors.figmaPinePrimary,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      handleMerchantApiError(
        context,
        e,
        fallbackMessage: 'Could not update the product.',
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MerchantProductFormScaffold(
      title: 'Edit Your Product',
      subtitle: 'Edit your product details, set pricing and discounts, and define the pickup schedule.',
      initialProduct: widget.product,
      isSubmitting: _isSubmitting,
      onCancel: () => Navigator.pop(context),
      onSubmit: _handleSubmit,
      bottomNavigationBar: MerchantBottomNav(
        currentIndex: 1,
        onTap: (index) =>
            navigateMerchantBottomTab(context, index, isProductSubPage: true),
      ),
    );
  }
}
