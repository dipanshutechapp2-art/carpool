import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:poolmate/app/auth_screen/information_screen.dart';
import 'package:poolmate/app/dashboard_screen.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/constant/show_toast_dialog.dart';
import 'package:poolmate/controller/otp_controller.dart';
import 'package:poolmate/model/user_model.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:poolmate/themes/round_button_fill.dart';
import 'package:poolmate/utils/dark_theme_provider.dart';
import 'package:poolmate/utils/fire_store_utils.dart';
import 'package:poolmate/utils/notification_service.dart';
import 'package:provider/provider.dart';

class OtpScreen extends StatelessWidget {
  const OtpScreen({super.key});

  @override
Widget build(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;

  return GetX<OtpController>(
    init: OtpController(),
    builder: (controller) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: isDark ? AppThemeData.grey900 : AppThemeData.grey50,
          centerTitle: true,
          leading: InkWell(
            onTap: () => Get.back(),
            child: Icon(Icons.arrow_back_outlined, color: isDark ? Colors.white : Colors.black),
          ),
          title: Text(
            "Verify Mobile Number".tr,
            style: TextStyle(
              color: isDark ? AppThemeData.grey100 : AppThemeData.grey800,
              fontFamily: AppThemeData.semiBold,
              fontSize: 16,
            ),
          ),
        ),
        body: controller.isLoading.value
            ? Constant.loader()
            : SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Enter the 6 digit code we’re sent to ${controller.countryCode.value} ${Constant.maskingString(controller.phoneNumber.value, 3)}".tr,
                        style: TextStyle(
                          color: isDark ? AppThemeData.grey200 : AppThemeData.grey700,
                          fontSize: 16,
                          fontFamily: AppThemeData.regular,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 40),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: PinCodeTextField(
                          length: 6,
                          appContext: context,
                          keyboardType: TextInputType.phone,
                          enablePinAutofill: true,
                          hintCharacter: "-",
                          hintStyle: TextStyle(
                            color: isDark ? AppThemeData.grey50 : AppThemeData.grey900,
                            fontFamily: AppThemeData.regular,
                          ),
                          textStyle: TextStyle(
                            color: isDark ? AppThemeData.grey50 : AppThemeData.grey900,
                            fontFamily: AppThemeData.regular,
                          ),
                          pinTheme: PinTheme(
                            fieldHeight: 50,
                            fieldWidth: 45,
                            selectedColor: AppThemeData.primary300,
                            activeColor: isDark ? AppThemeData.grey800 : AppThemeData.grey100,
                            inactiveColor: isDark ? const Color.fromARGB(255, 114, 114, 114) : AppThemeData.grey100,
                            disabledColor: isDark ? AppThemeData.grey100 : AppThemeData.grey100,
                            shape: PinCodeFieldShape.box,
                            errorBorderColor: isDark ? AppThemeData.grey600 : AppThemeData.grey300,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          cursorColor: AppThemeData.primary300,
                          controller: controller.otpController.value,
                          onCompleted: (v) {},
                          onChanged: (value) {},
                        ),
                      ),
                      const SizedBox(height: 50),
                      RoundedButtonFill(
                        title: "Verify & Next".tr,
                        color: AppThemeData.primary300,
                        textColor: AppThemeData.grey50,
                        onPress: () async {
                          if (controller.otpController.value.text.length == 6) {
                            ShowToastDialog.showLoader("Verify otp".tr);
                            PhoneAuthCredential credential = PhoneAuthProvider.credential(
                              verificationId: controller.verificationId.value,
                              smsCode: controller.otpController.value.text,
                            );

                            String fcmToken = await NotificationService.getToken();

                            await FirebaseAuth.instance.signInWithCredential(credential).then((value) async {
                              if (value.additionalUserInfo!.isNewUser) {
                                UserModel userModel = UserModel()
                                  ..id = value.user!.uid
                                  ..countryCode = controller.countryCode.value
                                  ..phoneNumber = controller.phoneNumber.value
                                  ..loginType = Constant.phoneLoginType
                                  ..fcmToken = fcmToken;

                                ShowToastDialog.closeLoader();
                                Get.off(const InformationScreen(), arguments: {"userModel": userModel});
                              } else {
                                final userExists = await FireStoreUtils.userExistOrNot(value.user!.uid);
                                ShowToastDialog.closeLoader();
                                if (userExists) {
                                  UserModel? userModel = await FireStoreUtils.getUserProfile(value.user!.uid);
                                  if (userModel?.isActive == true) {
                                    Get.offAll(const DashBoardScreen());
                                  } else {
                                    await FirebaseAuth.instance.signOut();
                                    ShowToastDialog.showToast("This user is disabled. Please contact admin.".tr);
                                  }
                                } else {
                                  UserModel userModel = UserModel()
                                    ..id = value.user!.uid
                                    ..countryCode = controller.countryCode.value
                                    ..phoneNumber = controller.phoneNumber.value
                                    ..loginType = Constant.phoneLoginType
                                    ..fcmToken = fcmToken;

                                  Get.off(const InformationScreen(), arguments: {"userModel": userModel});
                                }
                              }
                            }).catchError((error) {
                              ShowToastDialog.closeLoader();
                              ShowToastDialog.showToast("Invalid Code".tr);
                            });
                          } else {
                            ShowToastDialog.showToast("Enter valid OTP".tr);
                          }
                        },
                      ),
                      const SizedBox(height: 40),
                      Text.rich(
                        TextSpan(
                          text: "${'Didn’t receive any code? '.tr} ",
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            fontSize: 14,
                            fontFamily: AppThemeData.medium,
                            color: isDark ? AppThemeData.grey100 : AppThemeData.grey800,
                          ),
                          children: [
                            TextSpan(
                              text: 'Send Again'.tr,
                              recognizer: TapGestureRecognizer()
                                ..onTap = () {
                                  controller.otpController.value.clear();
                                  controller.sendOTP();
                                },
                              style: TextStyle(
                                color: AppThemeData.primary300,
                                fontWeight: FontWeight.w500,
                                fontSize: 14,
                                fontFamily: AppThemeData.medium,
                                decoration: TextDecoration.underline,
                                decorationColor: AppThemeData.primary300,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      );
    },
  );
}
}
