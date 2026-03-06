import 'package:flutter/material.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:wallet_flutter/utils/wa_colors.dart';
import 'package:wallet_flutter/utils/wa_constants.dart';

class PurchaseButton extends StatelessWidget {
  const PurchaseButton({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        body: AppButton(
          text: "Purchase for more screen",
          color: waPrimaryColor,
          textStyle: boldTextStyle(color: Colors.white),
          shapeBorder: RoundedRectangleBorder(borderRadius: radius(10)),
          onTap: () {
            launchUrl(purchaseURL);
          },
        ).center(),
      ),
    );
  }
}
