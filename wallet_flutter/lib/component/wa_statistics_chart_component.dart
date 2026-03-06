import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:wallet_flutter/utils/wa_colors.dart';

class WAStatisticsChartComponent extends StatefulWidget {
  static String tag = '/WAStatisticsChartComponent';

  const WAStatisticsChartComponent({Key? key}) : super(key: key);

  @override
  WAStatisticsChartComponentState createState() =>
      WAStatisticsChartComponentState();
}

class WAStatisticsChartComponentState
    extends State<WAStatisticsChartComponent> {
  final Color leftBarColor = waPrimaryColor;
  final Color rightBarColor = Colors.red;
  late final double width = 7;

  late List<BarChartGroupData> rawBarGroups;
  late List<BarChartGroupData> showingBarGroups;

  int touchedGroupIndex = -1;

  @override
  void initState() {
    super.initState();
    init();
  }

  init() async {
    final barGroup1 = makeGroupData(0, 5, 12);
    final barGroup2 = makeGroupData(1, 16, 12);
    final barGroup3 = makeGroupData(2, 18, 5);
    final barGroup4 = makeGroupData(3, 20, 16);
    final barGroup5 = makeGroupData(4, 17, 6);
    final barGroup6 = makeGroupData(5, 19, 1.5);
    final barGroup7 = makeGroupData(6, 10, 1.5);

    final items = [
      barGroup1,
      barGroup2,
      barGroup3,
      barGroup4,
      barGroup5,
      barGroup6,
      barGroup7,
    ];

    rawBarGroups = items;

    showingBarGroups = rawBarGroups;
  }

  @override
  void setState(fn) {
    if (mounted) super.setState(fn);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 300,
      padding: const EdgeInsets.only(top: 16, right: 16, left: 16),
      child: BarChart(
        BarChartData(
          maxY: 20,
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 42,
                getTitlesWidget: (double value, TitleMeta meta) {
                  String text;
                  switch (value.toInt()) {
                    case 0:
                      text = 'Mn';
                      break;
                    case 1:
                      text = 'Te';
                      break;
                    case 2:
                      text = 'Wd';
                      break;
                    case 3:
                      text = 'Tu';
                      break;
                    case 4:
                      text = 'Fr';
                      break;
                    case 5:
                      text = 'St';
                      break;
                    case 6:
                      text = 'Sn';
                      break;
                    default:
                      text = '';
                      break;
                  }
                  return SideTitleWidget(
                    meta: meta,
                    space: 16,
                    child: Text(text, style: secondaryTextStyle(size: 10)),
                  );
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (value, meta) {
                  String text;
                  if (value == 0) {
                    text = '100k';
                  } else if (value == 10) {
                    text = '20k';
                  } else if (value == 19) {
                    text = '25k';
                  } else if (value == 5) {
                    text = '14k';
                  } else {
                    text = '';
                  }
                  return SideTitleWidget(
                    meta: meta,
                    space: 16,
                    child: Text(text, style: secondaryTextStyle(size: 10)),
                  );
                },
              ),
            ),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(
            show: false,
          ),
          barGroups: showingBarGroups,
        ),
      ).center(),
    ).paddingAll(16).center();
  }

  BarChartGroupData makeGroupData(int x, double y1, double y2) {
    return BarChartGroupData(
      barsSpace: 4,
      x: x,
      barRods: [
        BarChartRodData(toY: y1, color: leftBarColor, width: width),
        BarChartRodData(toY: y2, color: rightBarColor, width: width),
      ],
    );
  }
}
