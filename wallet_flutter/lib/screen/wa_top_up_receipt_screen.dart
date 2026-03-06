import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:wallet_flutter/component/wa_send_via_component.dart';
import 'package:wallet_flutter/model/wallet_app_model.dart';
import 'package:wallet_flutter/screen/wa_dashboard_screen.dart';
import 'package:wallet_flutter/utils/wa_colors.dart';
import 'package:wallet_flutter/utils/wa_multiple_pointed_edge_clipper.dart';
import 'package:wallet_flutter/utils/wa_my_seperator.dart';

class WATopUpReceiptScreen extends StatefulWidget {
  static String tag = '/WATopUpReceiptScreen';

  final WACardModel? card;

  const WATopUpReceiptScreen({Key? key, this.card}) : super(key: key);

  @override
  WATopUpReceiptScreenState createState() => WATopUpReceiptScreenState();
}

class WATopUpReceiptScreenState extends State<WATopUpReceiptScreen> {
  @override
  void initState() {
    super.initState();
    init();
  }

  Future<void> init() async {
    setStatusBarColor(Colors.white, statusBarIconBrightness: Brightness.dark);
  }

  @override
  void dispose() {
    setStatusBarColor(Colors.white, statusBarIconBrightness: Brightness.dark);
    super.dispose();
  }

  @override
  void setState(fn) {
    if (mounted) super.setState(fn);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text('Top Up Receipt',
              style: boldTextStyle(color: Colors.black, size: 20)),
          centerTitle: true,
          elevation: 0.0,
          systemOverlayStyle: SystemUiOverlayStyle.dark,
          automaticallyImplyLeading: false,
        ),
        body: Container(
          height: context.height(),
          padding: const EdgeInsets.only(top: 60, bottom: 16),
          width: context.width(),
          child: SingleChildScrollView(
            child: Stack(
              alignment: AlignmentDirectional.topCenter,
              children: [
                ClipPath(
                  clipper: MultiplePointedEdgeClipper(),
                  child: Container(
                    decoration: boxDecorationRoundedWithShadow(16,
                        shadowColor: Colors.grey.withValues(alpha: 0.3)),
                    margin:
                        const EdgeInsets.only(left: 16, right: 16, top: 100),
                    padding: const EdgeInsets.only(
                        top: 110, left: 16, right: 16, bottom: 50),
                    width: context.width(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Done!', style: secondaryTextStyle()).center(),
                        4.height,
                        Text('Top up Completed', style: boldTextStyle(size: 18))
                            .center(),
                        8.height,
                        Text('Total Top up Amount', style: secondaryTextStyle())
                            .center(),
                        4.height,
                        Text('\$500.00', style: boldTextStyle(size: 18))
                            .center(),
                        16.height,
                        WAMySeparator(
                            color: Colors.grey.withValues(alpha: 0.2), height: 2),
                        16.height,
                        Text('Top Up Destination', style: secondaryTextStyle()),
                        16.height,
                        Container(
                          padding: const EdgeInsets.all(10),
                          width: context.width(),
                          decoration: boxDecorationRoundedWithShadow(16),
                          child: WASendViaComponent(item: widget.card),
                        ),
                        16.height,
                        AppButton(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 30, vertical: 16),
                          text: "Back to home",
                          color: waPrimaryColor,
                          textColor: Colors.white,
                          shapeBorder: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30)),
                          onTap: () {
                            const WADashboardScreen()
                                .launch(context, isNewTask: true);
                          },
                        ).center(),
                        16.height,
                        Text('Download Receipt',
                                style: boldTextStyle(
                                    color: waPrimaryColor, size: 14))
                            .center(),
                      ],
                    ),
                  ),
                ),
                Image.asset('assets/wa_credit_card_bg.png',
                    height: 200, width: 200, fit: BoxFit.cover),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
