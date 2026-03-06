import 'package:flutter/material.dart';
import 'package:wallet_flutter/component/purchase_button.dart';

class WAVoucherScreen extends StatefulWidget {
  static String tag = '/WAVoucherScreen';

  const WAVoucherScreen({Key? key}) : super(key: key);

  @override
  WAVoucherScreenState createState() => WAVoucherScreenState();
}

class WAVoucherScreenState extends State<WAVoucherScreen> {
  @override
  void initState() {
    super.initState();
    init();
  }

  Future<void> init() async {
    //
  }

  @override
  void setState(fn) {
    if (mounted) super.setState(fn);
  }

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      child: PurchaseButton(),
    );
  }
}
