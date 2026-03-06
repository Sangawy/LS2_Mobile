import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:wallet_flutter/component/wa_operation_component.dart';
import 'package:wallet_flutter/model/wallet_app_model.dart';
import 'package:wallet_flutter/utils/wa_data_generator.dart';

class WAOperatorsScreen extends StatefulWidget {
  static String tag = '/WAOperatorsScreen';

  const WAOperatorsScreen({Key? key}) : super(key: key);

  @override
  WAOperatorsScreenState createState() => WAOperatorsScreenState();
}

class WAOperatorsScreenState extends State<WAOperatorsScreen> {
  List<WAOperationsModel> operationsList = waOperationList();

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
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(
          'Operators',
          style: boldTextStyle(color: Colors.black, size: 20),
        ),
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: boxDecorationWithRoundedCorners(
            backgroundColor: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
          ),
          child: const Icon(Icons.arrow_back),
        ).onTap(() {
          finish(context);
        }),
        centerTitle: true,
        elevation: 0.0,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      body: Container(
        height: context.height(),
        width: context.width(),
        padding: const EdgeInsets.only(top: 80),
        decoration: const BoxDecoration(
            image: DecorationImage(
                image: AssetImage('assets/wa_bg.jpg'), fit: BoxFit.cover)),
        child: Container(
          margin: const EdgeInsets.only(top: 30),
          decoration: boxDecorationRoundedWithShadow(
            16,
            backgroundColor: Colors.white,
          ),
          child: SingleChildScrollView(
            child: Wrap(
              spacing: 16,
              runSpacing: 16,
              alignment: WrapAlignment.center,
              children: operationsList.map((item) {
                return Container(
                  padding: const EdgeInsets.only(
                      top: 16, bottom: 8, left: 8, right: 8),
                  decoration: boxDecorationRoundedWithShadow(16),
                  alignment: AlignmentDirectional.center,
                  width: context.width() * 0.27,
                  child: WAOperationComponent(
                    itemModel: item,
                  ),
                ).onTap(() {
                  item.widget.launch(context);
                });
              }).toList(),
            ).paddingAll(16),
          ),
        ),
      ),
    );
  }
}
