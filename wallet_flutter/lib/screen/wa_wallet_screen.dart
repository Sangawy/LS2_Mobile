import 'package:flutter/material.dart';
import 'package:wallet_flutter/component/purchase_button.dart';
import 'package:wallet_flutter/model/wallet_app_model.dart';
import 'package:wallet_flutter/utils/wa_data_generator.dart';

class WAWalletScreen extends StatefulWidget {
  static String tag = '/WAWalletScreen';

  const WAWalletScreen({Key? key}) : super(key: key);

  @override
  WAWalletScreenState createState() => WAWalletScreenState();
}

class WAWalletScreenState extends State<WAWalletScreen> {
  List<WAWalletUserModel> walletUserList = waWalletUserList();
  List<WACardModel> walletList = waCardList();
  List<WATransactionModel> transactionList = waTransactionList();

  PageController? pageController;
  int currentPosition = 1;

  @override
  void initState() {
    super.initState();
    init();
  }

  init() async {
    pageController =
        PageController(initialPage: currentPosition, viewportFraction: 0.8);
  }

  @override
  void dispose() {
    super.dispose();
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
