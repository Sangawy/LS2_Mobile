import 'package:flutter/material.dart';
import 'package:wallet_flutter/component/purchase_button.dart';

class WACreditCardScreen extends StatefulWidget {
  static String tag = '/WACreditCardScreen';

  const WACreditCardScreen({Key? key}) : super(key: key);

  @override
  WACreditCardScreenState createState() => WACreditCardScreenState();
}

class WACreditCardScreenState extends State<WACreditCardScreen> {
  @override
  void initState() {
    super.initState();
    init();
  }

  init() async {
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
