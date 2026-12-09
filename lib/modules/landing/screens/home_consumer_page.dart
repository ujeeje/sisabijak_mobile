import 'package:flutter/material.dart';

import '../../merchant_location/controllers/merchant_location_controller.dart';
import 'consumer_main_shell.dart';

class HomeConsumerPage extends StatelessWidget {
  final int initialIndex;
  final MerchantLocationController? mapController;

  const HomeConsumerPage({
    super.key,
    this.initialIndex = 0,
    this.mapController,
  });

  @override
  Widget build(BuildContext context) {
    return ConsumerMainShell(
      initialIndex: initialIndex,
      mapController: mapController,
    );
  }
}
