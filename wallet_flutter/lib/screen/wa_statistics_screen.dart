import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:wallet_flutter/component/wa_categories_component.dart';
import 'package:wallet_flutter/component/wa_statistics_chart_component.dart';
import 'package:wallet_flutter/component/wa_statistics_component.dart';
import 'package:wallet_flutter/model/wallet_app_model.dart';
import 'package:wallet_flutter/utils/wa_data_generator.dart';
import 'package:wallet_flutter/utils/wa_widgets.dart';

class WAStatisticScreen extends StatefulWidget {
  static String tag = '/WAStatisticScreen';

  const WAStatisticScreen({Key? key}) : super(key: key);

  @override
  WAStatisticScreenState createState() => WAStatisticScreenState();
}

class WAStatisticScreenState extends State<WAStatisticScreen> {
  List<WATransactionModel> categoriesList = waCategoriesList();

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
    return SafeArea(
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text('Statistics',
              style: boldTextStyle(color: Colors.black, size: 20)),
          centerTitle: true,
          automaticallyImplyLeading: false,
          elevation: 0.0,
          systemOverlayStyle: SystemUiOverlayStyle.dark,
        ),
        body: Container(
          height: context.height(),
          width: context.width(),
          padding: const EdgeInsets.only(top: 60),
          decoration: const BoxDecoration(
              image: DecorationImage(
                  image: AssetImage('assets/wa_bg.jpg'), fit: BoxFit.cover)),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const WAStatisticsComponent(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Overview', style: boldTextStyle(size: 20)),
                    16.height,
                    SizedBox(
                      width: 100,
                      height: 50,
                      child: DropdownButtonFormField(
                        initialValue: overViewList[0],
                        isExpanded: true,
                        decoration: waInputDecoration(
                            bgColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 8)),
                        items: overViewList.map((String? value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value!, style: boldTextStyle(size: 14)),
                          );
                        }).toList(),
                        onChanged: (value) {
                          //
                        },
                      ),
                    ),
                  ],
                ).paddingOnly(left: 16, right: 16, top: 16),
                const WAStatisticsChartComponent(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Categories', style: boldTextStyle(size: 20)),
                    const Icon(Icons.play_arrow, color: Colors.grey),
                  ],
                ).paddingOnly(left: 16, right: 16),
                16.height,
                Column(
                  children: categoriesList.map((categoryItem) {
                    return WACategoriesComponent(categoryModel: categoryItem);
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
