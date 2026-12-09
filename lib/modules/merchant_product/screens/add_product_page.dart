import 'package:flutter/material.dart';

import '../../../common/constants/colors.dart';
import '../../../common/widgets/merchant_bottom_nav.dart';
import '../services/merchant_product_service.dart';
import '../widgets/merchant_product_form.dart';
import 'my_products_page.dart';

class AddProductPage extends StatefulWidget {
  const AddProductPage({super.key});

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  bool _isSubmitting = false;

  Future<void> _handleSubmit(MerchantProductFormResult data) async {
    setState(() => _isSubmitting = true);
    try {
      await MerchantProductService.instance.createProduct(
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
          content: Text('Product added successfully.'),
          backgroundColor: AppColors.figmaPinePrimary,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      handleMerchantApiError(
        context,
        e,
        fallbackMessage: 'Could not add the product.',
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MerchantProductFormScaffold(
      title: 'Add Your Product',
      subtitle: 'Enter your product details, set pricing and discounts, and define the pickup schedule.',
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
