import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:wallet_flutter/screen/wa_register_screen.dart';
import 'package:wallet_flutter/services/api_service.dart';
import 'package:wallet_flutter/utils/wa_colors.dart';
import 'package:wallet_flutter/utils/wa_widgets.dart';

import 'wa_edit_profile_screen.dart';

class WALoginScreen extends StatefulWidget {
  static String tag = '/WALoginScreen';

  const WALoginScreen({Key? key}) : super(key: key);

  @override
  WALoginScreenState createState() => WALoginScreenState();
}

class WALoginScreenState extends State<WALoginScreen> {
  var usernameController = TextEditingController();
  var passwordController = TextEditingController();
  FocusNode usernameFocusNode = FocusNode();
  FocusNode passWordFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    init();
  }

  Future<void> init() async {}

  @override
  void dispose() {
    super.dispose();
  }

  @override
  void setState(fn) {
    if (mounted) super.setState(fn);
  }

  void _handleLogin() async {
    if (usernameController.text.isEmpty || passwordController.text.isEmpty) {
      toast("تکایە ناوی بەکارهێنەر و وشەی تێپەڕ بنووسە");
      return;
    }

    try {
      showLoading();
      final response = await ApiService().dio.post(
            '',
            data: FormData.fromMap({
              'action': 'login',
              'username': usernameController.text,
              'password': passwordController.text,
              'user_type': 'customer',
            }),
          );
      hideLoading();

      if (response.data['success'] == true) {
        if (!mounted) return;
        toast("بەخێربێیت (سەرکەوتوو بوو)");
        const WAEditProfileScreen(isEditProfile: false)
            .launch(context, isNewTask: true);
      } else {
        String msg = response.data['message'];
        toast(msg);
      }
    } catch (e) {
      hideLoading();
      toast("هەڵەیەک ڕوویدا: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        body: Container(
          width: context.width(),
          height: context.height(),
          decoration: const BoxDecoration(
              image: DecorationImage(
                  image: AssetImage('assets/wa_bg.jpg'), fit: BoxFit.cover)),
          child: SingleChildScrollView(
            child: Column(
              children: <Widget>[
                50.height,
                Text("Log In", style: boldTextStyle(size: 24)),
                Container(
                  margin: const EdgeInsets.all(16),
                  child: Stack(
                    alignment: Alignment.topCenter,
                    children: <Widget>[
                      Container(
                        width: context.width(),
                        padding: const EdgeInsets.only(
                            left: 16, right: 16, bottom: 16),
                        margin: const EdgeInsets.only(top: 55.0),
                        decoration: boxDecorationWithShadow(
                            borderRadius: BorderRadius.circular(30)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(
                                  height: 50,
                                ),
                                Text("Username / Mobile",
                                    style: boldTextStyle(size: 14)),
                                8.height,
                                AppTextField(
                                  decoration: waInputDecoration(
                                      hint: 'Enter your ID or phone here',
                                      prefixIcon: Icons.person_outline),
                                  textFieldType: TextFieldType.NAME,
                                  keyboardType: TextInputType.name,
                                  controller: usernameController,
                                  focus: usernameFocusNode,
                                  nextFocus: passWordFocusNode,
                                ),
                                16.height,
                                Text("Password",
                                    style: boldTextStyle(size: 14)),
                                8.height,
                                AppTextField(
                                  decoration: waInputDecoration(
                                      hint: 'Enter your password here',
                                      prefixIcon: Icons.lock_outline),
                                  suffixIconColor: waPrimaryColor,
                                  textFieldType: TextFieldType.PASSWORD,
                                  isPassword: true,
                                  keyboardType: TextInputType.visiblePassword,
                                  controller: passwordController,
                                  focus: passWordFocusNode,
                                ),
                                16.height,
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: Text("Forgot password?",
                                      style: primaryTextStyle()),
                                ),
                                30.height,
                                AppButton(
                                        text: "Log In",
                                        color: waPrimaryColor,
                                        textColor: Colors.white,
                                        shapeBorder: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(30)),
                                        width: context.width(),
                                        onTap: () {
                                          _handleLogin();
                                        })
                                    .paddingOnly(
                                        left: context.width() * 0.1,
                                        right: context.width() * 0.1),
                                30.height,
                                SizedBox(
                                  width: 200,
                                  child: Row(
                                    children: [
                                      const Divider(thickness: 2).expand(),
                                      8.width,
                                      Text('or',
                                          style: boldTextStyle(
                                              size: 16, color: Colors.grey)),
                                      8.width,
                                      const Divider(thickness: 2).expand(),
                                    ],
                                  ),
                                ).center(),
                                30.height,
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      decoration:
                                          boxDecorationRoundedWithShadow(16),
                                      padding: const EdgeInsets.all(16),
                                      child: Image.asset(
                                          'assets/wa_facebook.png',
                                          width: 40,
                                          height: 40),
                                    ),
                                    30.width,
                                    Container(
                                      decoration:
                                          boxDecorationRoundedWithShadow(16),
                                      padding: const EdgeInsets.all(16),
                                      child: Image.asset(
                                          'assets/wa_google_logo.png',
                                          width: 40,
                                          height: 40),
                                    ),
                                  ],
                                ).center(),
                                30.height,
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text('Don\'t have an account?',
                                        style: primaryTextStyle(
                                            color: Colors.grey)),
                                    4.width,
                                    Text('Register here',
                                        style:
                                            boldTextStyle(color: Colors.black)),
                                  ],
                                ).onTap(() {
                                  const WARegisterScreen().launch(context);
                                }).center(),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Container(
                        alignment: Alignment.center,
                        height: 100,
                        width: 100,
                        decoration: boxDecorationRoundedWithShadow(30),
                        child: Image.asset(
                          'assets/wa_app_logo.png',
                          height: 60,
                          width: 60,
                          fit: BoxFit.cover,
                        ),
                      )
                    ],
                  ),
                ),
                16.height,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
