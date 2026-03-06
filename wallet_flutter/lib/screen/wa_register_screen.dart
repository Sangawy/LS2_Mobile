import 'package:flutter/material.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:wallet_flutter/screen/wa_login_screen.dart';
import 'package:wallet_flutter/services/api_service.dart';
import 'package:wallet_flutter/utils/wa_colors.dart';
import 'package:wallet_flutter/utils/wa_widgets.dart';

class WARegisterScreen extends StatefulWidget {
  static String tag = '/WARegisterScreen';

  const WARegisterScreen({Key? key}) : super(key: key);

  @override
  WARegisterScreenState createState() => WARegisterScreenState();
}

class WARegisterScreenState extends State<WARegisterScreen> {
  var fullNameController = TextEditingController(); // This will be 'naw'
  var usernameController = TextEditingController(); // This will be 'logo'
  var mobileController = TextEditingController();
  var passwordController = TextEditingController();
  var confirmPasswordController = TextEditingController();

  FocusNode fullNameFocusNode = FocusNode();
  FocusNode usernameFocusNode = FocusNode();
  FocusNode mobileFocusNode = FocusNode();
  FocusNode passWordFocusNode = FocusNode();
  FocusNode confirmPassWordFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    init();
  }

  Future<void> init() async {
    //
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  void setState(fn) {
    if (mounted) super.setState(fn);
  }

  void _handleRegister() async {
    if (fullNameController.text.isEmpty ||
        mobileController.text.isEmpty ||
        passwordController.text.isEmpty) {
      toast("تکایە هەموو خانەکان پڕ بکەرەوە");
      return;
    }

    if (passwordController.text != confirmPasswordController.text) {
      toast("وشەی تێپەڕ دەبێت وەک یەک بن");
      return;
    }

    try {
      showLoading();
      final response = await ApiService().register(
        naw: fullNameController.text,
        username: usernameController.text,
        mobil: mobileController.text,
        password: passwordController.text,
      );
      hideLoading();

      if (response.data['success'] == true) {
        if (!mounted) return;
        showConfirmDialog(
          context,
          'Registration successful. Please wait until the admin confirms it.',
          positiveText: 'باشە',
          onAccept: () {
            const WALoginScreen().launch(context, isNewTask: true);
          },
        );
      } else {
        toast(response.data['message']);
      }
    } catch (e) {
      hideLoading();
      toast("هەڵەیەک ڕوویدا لە کاتی پەیوەندی کردن: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: context.width(),
        height: context.height(),
        decoration: const BoxDecoration(
          image: DecorationImage(
              image: AssetImage('assets/wa_bg.jpg'), fit: BoxFit.cover),
        ),
        child: SingleChildScrollView(
          child: Column(
            children: <Widget>[
              50.height,
              Text("Register New Account", style: boldTextStyle(size: 24)),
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
                              50.height,
                              Text("Full Name (ناو)",
                                  style: boldTextStyle(size: 14)),
                              8.height,
                              AppTextField(
                                decoration: waInputDecoration(
                                    hint: 'Enter your full name here',
                                    prefixIcon: Icons.person_outline_outlined),
                                textFieldType: TextFieldType.NAME,
                                keyboardType: TextInputType.name,
                                controller: fullNameController,
                                focus: fullNameFocusNode,
                                nextFocus: mobileFocusNode,
                              ),
                              16.height,
                              Text("Mobile No. (مۆبایل)",
                                  style: boldTextStyle(size: 14)),
                              8.height,
                              AppTextField(
                                decoration: waInputDecoration(
                                    hint: 'Enter your mobile number',
                                    prefixIcon: Icons.phone_android_outlined),
                                textFieldType: TextFieldType.PHONE,
                                keyboardType: TextInputType.phone,
                                controller: mobileController,
                                focus: mobileFocusNode,
                                nextFocus: usernameFocusNode,
                              ),
                              16.height,
                              Text("Username / ID (ئەکاونت ئای دی)",
                                  style: boldTextStyle(size: 14)),
                              8.height,
                              AppTextField(
                                decoration: waInputDecoration(
                                    hint: 'Choose a username or ID',
                                    prefixIcon: Icons.alternate_email_outlined),
                                textFieldType: TextFieldType.NAME,
                                keyboardType: TextInputType.text,
                                controller: usernameController,
                                focus: usernameFocusNode,
                                nextFocus: passWordFocusNode,
                              ),
                              16.height,
                              Text("Password (وشەی تێپەڕ)",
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
                                nextFocus: confirmPassWordFocusNode,
                              ),
                              16.height,
                              Text("Confirm Password (دڵنیای وشەی تێپەڕ)",
                                  style: boldTextStyle(size: 14)),
                              8.height,
                              AppTextField(
                                decoration: waInputDecoration(
                                    hint: 'Re-type password',
                                    prefixIcon: Icons.lock_outline),
                                suffixIconColor: waPrimaryColor,
                                textFieldType: TextFieldType.PASSWORD,
                                isPassword: true,
                                keyboardType: TextInputType.visiblePassword,
                                controller: confirmPasswordController,
                                focus: confirmPassWordFocusNode,
                              ),
                              30.height,
                              AppButton(
                                      text: "Register Account (تۆمارکردنی ئەکاونت)",
                                      color: waPrimaryColor,
                                      textColor: Colors.white,
                                      shapeBorder:
                                          RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(30)),
                                      width: context.width(),
                                      onTap: () {
                                        _handleRegister();
                                      })
                                  .paddingOnly(
                                      left: context.width() * 0.1,
                                      right: context.width() * 0.1),
                              30.height,
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text('Already have an account?',
                                      style:
                                          primaryTextStyle(color: Colors.grey)),
                                  4.width,
                                  Text('Log In here',
                                      style:
                                          boldTextStyle(color: Colors.black)),
                                ],
                              ).onTap(() {
                                finish(context);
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
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
