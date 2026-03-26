import 'dart:io';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:poolmate/app/terms_and_condition/terms_and_condition_screen.dart';
import 'package:poolmate/constant/show_toast_dialog.dart';
import 'package:poolmate/controller/login_controller.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:poolmate/themes/responsive.dart';
import 'package:poolmate/themes/round_button_fill.dart';
import 'package:poolmate/utils/dark_theme_provider.dart';
import 'package:provider/provider.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);

    // Get system theme brightness
    final brightness = MediaQuery.of(context).platformBrightness;
    final isSystemDark = brightness == Brightness.dark;

    // Use system theme if available, otherwise fall back to custom theme provider
    final isDarkMode = themeChange.getThem() || isSystemDark;

    return GetX(
        init: LoginController(),
        builder: (controller) {
          return Scaffold(
            backgroundColor:
                isDarkMode ? AppThemeData.grey900 : AppThemeData.grey50,
            appBar: AppBar(
              backgroundColor:
                  isDarkMode ? AppThemeData.grey900 : AppThemeData.grey50,
              elevation: 0,
              centerTitle: true,
              leading: InkWell(
                  onTap: () {
                    Get.back();
                  },
                  child: Icon(
                    Icons.close,
                    color: isDarkMode
                        ? AppThemeData.grey100
                        : AppThemeData.grey800,
                  )),
              title: Text(
                controller.isLogin.value ? "Login".tr : "Sign up".tr,
                style: TextStyle(
                    color: isDarkMode
                        ? AppThemeData.grey100
                        : AppThemeData.grey800,
                    fontFamily: AppThemeData.semiBold,
                    fontSize: 16),
              ),
            ),
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    /// 📌 Combined Country Code + Phone Number Input
                    Container(
                      width: Responsive.width(100, context),
                      decoration: BoxDecoration(
                        color: isDarkMode
                            ? AppThemeData.grey800
                            : AppThemeData.grey100,
                        borderRadius:
                            const BorderRadius.all(Radius.circular(12)),
                        border: Border.all(
                          color: isDarkMode
                              ? AppThemeData.grey700
                              : AppThemeData.grey200,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                         CountryCodePicker(
  onChanged: (value) {
    controller.countryCodeController.value.text = value.dialCode.toString();
  },
  // Set default country to USA
  initialSelection: 'US',
  favorite: ['+1', 'US'], // optional: keeps USA at top
  dialogTextStyle: TextStyle(
    color: isDarkMode ? AppThemeData.grey50 : AppThemeData.grey900,
    fontWeight: FontWeight.w500,
    fontFamily: AppThemeData.medium,
  ),
  dialogBackgroundColor:
      isDarkMode ? AppThemeData.grey800 : AppThemeData.grey100,
  flagDecoration: const BoxDecoration(
    borderRadius: BorderRadius.all(Radius.circular(4)),
  ),
  textStyle: TextStyle(
    fontSize: 14,
    color: isDarkMode ? AppThemeData.grey50 : AppThemeData.grey900,
    fontFamily: AppThemeData.medium,
  ),
  searchDecoration: InputDecoration(
    filled: true,
    fillColor: isDarkMode ? AppThemeData.grey700 : AppThemeData.grey50,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide.none,
    ),
  ),
),
  Expanded(
                            child: TextField(
                              controller: controller.phoneNumber.value,
                              keyboardType: TextInputType.number,
                              style: TextStyle(
                                color: isDarkMode
                                    ? AppThemeData.grey50
                                    : AppThemeData.grey900,
                                fontFamily: AppThemeData.medium,
                                fontSize: 14,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Enter phone number'.tr,
                                border: InputBorder.none,
                                contentPadding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Next Button
                    RoundedButtonFill(
                      title: "Next".tr,
                      color: AppThemeData.primary300,
                      textColor: AppThemeData.grey50,
                      onPress: () {
                        if (controller.phoneNumber.value.text.isEmpty) {
                          ShowToastDialog.showToast(
                              "Please enter mobile number".tr);
                        } else {
                          controller.sendCode();
                        }
                      },
                    ),

                    // OR Divider
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 40, vertical: 32),
                      child: Row(
                        children: [
                          Expanded(
                              child: Divider(
                            thickness: 1,
                            color: isDarkMode
                                ? AppThemeData.grey700
                                : AppThemeData.grey300,
                          )),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Text(
                              "OR".tr,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: isDarkMode
                                    ? AppThemeData.grey400
                                    : AppThemeData.grey600,
                                fontSize: 12,
                                fontFamily: AppThemeData.medium,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Expanded(
                              child: Divider(
                            thickness: 1,
                            color: isDarkMode
                                ? AppThemeData.grey700
                                : AppThemeData.grey300,
                          )),
                        ],
                      ),
                    ),

                    // Google Login Button
                    InkWell(
                      onTap: () {
                        controller.loginWithGoogle();
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: Responsive.width(100, context),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDarkMode
                              ? AppThemeData.grey800
                              : AppThemeData.grey100,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDarkMode
                                ? AppThemeData.grey700
                                : AppThemeData.grey200,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            SvgPicture.asset(
                              "assets/icons/ic_google.svg",
                              height: 24,
                              width: 24,
                              colorFilter: isDarkMode
                                  ? const ColorFilter.mode(
                                      Colors.white, BlendMode.srcIn)
                                  : null,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Continue with Google'.tr,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: isDarkMode
                                    ? AppThemeData.grey100
                                    : AppThemeData.grey800,
                                fontSize: 14,
                                fontFamily: AppThemeData.semiBold,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Apple Login Button (iOS only)
                    Platform.isIOS
                        ? InkWell(
                            onTap: () {
                              controller.loginWithApple();
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: Responsive.width(100, context),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: isDarkMode
                                    ? AppThemeData.grey800
                                    : AppThemeData.grey100,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isDarkMode
                                      ? AppThemeData.grey700
                                      : AppThemeData.grey200,
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  SvgPicture.asset(
                                    "assets/icons/ic_apple.svg",
                                    height: 24,
                                    width: 24,
                                    colorFilter: isDarkMode
                                        ? const ColorFilter.mode(
                                            Colors.white, BlendMode.srcIn)
                                        : null,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    'Continue with Apple'.tr,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: isDarkMode
                                          ? AppThemeData.grey100
                                          : AppThemeData.grey800,
                                      fontSize: 14,
                                      fontFamily: AppThemeData.semiBold,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : const SizedBox(),

                    // Login/Signup Toggle
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            controller.isLogin.value == false
                                ? 'Already a member? '.tr
                                : 'Not a member yet? '.tr,
                            style: TextStyle(
                                color: isDarkMode
                                    ? AppThemeData.grey300
                                    : AppThemeData.grey600,
                                fontFamily: AppThemeData.medium,
                                fontSize: 14),
                          ),
                          InkWell(
                            onTap: () {
                              controller.isLogin.value =
                                  !controller.isLogin.value;
                            },
                            child: Text(
                              controller.isLogin.value == false
                                  ? 'Log in'.tr
                                  : 'Sign up'.tr,
                              style: TextStyle(
                                color: AppThemeData.primary300,
                                fontFamily: AppThemeData.semiBold,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Terms and Conditions (Sign up only)
                    controller.isLogin.value == false
                        ? Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isDarkMode
                                  ? AppThemeData.grey800.withOpacity(0.5)
                                  : AppThemeData.grey100.withOpacity(0.5),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isDarkMode
                                    ? AppThemeData.grey700
                                    : AppThemeData.grey200,
                                width: 1,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(
                                          text:
                                              'By signing up, you accept our '.tr,
                                          style: TextStyle(
                                            color: isDarkMode
                                                ? AppThemeData.grey400
                                                : AppThemeData.grey600,
                                            fontSize: 12,
                                            fontFamily: AppThemeData.medium,
                                            fontWeight: FontWeight.w500,
                                          )),
                                      TextSpan(
                                          recognizer: TapGestureRecognizer()
                                            ..onTap = () {
                                              Get.to(
                                                const TermsAndConditionScreen(
                                                  type: "terms",
                                                ),
                                              );
                                            },
                                          text: 'Terms & Conditions'.tr,
                                          style: TextStyle(
                                            color: AppThemeData.primary300,
                                            fontSize: 12,
                                            fontFamily:
                                                AppThemeData.semiBold,
                                            fontWeight: FontWeight.w600,
                                            decoration:
                                                TextDecoration.underline,
                                          )),
                                      TextSpan(
                                          text: ' and '.tr,
                                          style: TextStyle(
                                            color: isDarkMode
                                                ? AppThemeData.grey400
                                                : AppThemeData.grey600,
                                            fontSize: 12,
                                            fontFamily: AppThemeData.medium,
                                            fontWeight: FontWeight.w500,
                                          )),
                                      TextSpan(
                                          text: 'Privacy Policy'.tr,
                                          recognizer: TapGestureRecognizer()
                                            ..onTap = () {
                                              Get.to(
                                                const TermsAndConditionScreen(
                                                  type: "privacy",
                                                ),
                                              );
                                            },
                                          style: TextStyle(
                                            color: AppThemeData.primary300,
                                            fontSize: 12,
                                            fontFamily:
                                                AppThemeData.semiBold,
                                            fontWeight: FontWeight.w600,
                                            decoration:
                                                TextDecoration.underline,
                                          )),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                    'This information is collected by POOLMATE for the purpose of creating your account, managing your booking, using and improving our service and ensuring the security of our platform.'
                                        .tr,
                                    style: TextStyle(
                                      color: isDarkMode
                                          ? AppThemeData.grey400
                                          : AppThemeData.grey600,
                                      fontSize: 11,
                                      fontFamily: AppThemeData.medium,
                                      fontWeight: FontWeight.w400,
                                      height: 1.4,
                                    ))
                              ],
                            ),
                          )
                        : const SizedBox()
                  ],
                ),
              ),
            ),
          );
        });
  }
}
