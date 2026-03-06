import 'package:flutter/material.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:wallet_flutter/model/wallet_app_model.dart';
import 'package:wallet_flutter/utils/wa_data_generator.dart';
import 'package:wallet_flutter/utils/wa_widgets.dart';

class WASendViaComponent extends StatefulWidget {
  static String tag = '/WASendViaComponent';

  final WACardModel? item;

  const WASendViaComponent({Key? key, this.item}) : super(key: key);

  @override
  WASendViaComponentState createState() => WASendViaComponentState();
}

class WASendViaComponentState extends State<WASendViaComponent> {
  List<WACardModel> sendViaCardList = waSendViaCardList();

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
    return Row(
      children: [
        Container(
          decoration: boxDecorationWithRoundedCorners(
              borderRadius: BorderRadius.circular(4),
              backgroundColor: widget.item!.color!),
          padding: const EdgeInsets.all(4),
          width: 60,
          height: 40,
          child: waCommonCachedNetworkImage('${widget.item!.image}',
              fit: BoxFit.fill, color: Colors.white),
        ),
        16.width,
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Bank Visa Card', style: boldTextStyle(size: 14), maxLines: 1),
            Text(widget.item!.cardNumber.validate(),
                style: secondaryTextStyle(size: 12))
          ],
        ),
      ],
    );
  }
}
