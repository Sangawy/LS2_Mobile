import 'package:flutter/material.dart';
import 'package:wallet_flutter/component/purchase_button.dart';

class WABillPayScreen extends StatefulWidget {
  static String tag = '/WABillPayScreen';

  const WABillPayScreen({Key? key}) : super(key: key);

  @override
  WABillPayScreenState createState() => WABillPayScreenState();
}

class WABillPayScreenState extends State<WABillPayScreen> {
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
    return const PurchaseButton();
  }
}
