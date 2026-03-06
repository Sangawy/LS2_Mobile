import 'package:flutter/material.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:wallet_flutter/screen/wa_walk_through_screen.dart';
import 'package:wallet_flutter/utils/wa_colors.dart';

class WASplashScreen extends StatefulWidget {
  static String tag = '/WASplashScreen';

  const WASplashScreen({Key? key}) : super(key: key);

  @override
  WASplashScreenState createState() => WASplashScreenState();
}

class WASplashScreenState extends State<WASplashScreen> {
  @override
  void initState() {
    super.initState();
    init();
  }

  Future<void> init() async {
    setStatusBarColor(waPrimaryColor,
        statusBarIconBrightness: Brightness.light);
    await Future.delayed(const Duration(seconds: 3));
    if (!mounted) return;
    finish(context);
    const WAWalkThroughScreen().launch(context, isNewTask: true);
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
        backgroundColor: waPrimaryColor,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/wa_app_logo.png',
              color: Colors.white,
              fit: BoxFit.cover,
              height: 100,
              width: 100,
            ).center(),
          ],
        ),
      ),
    );
  }
}
