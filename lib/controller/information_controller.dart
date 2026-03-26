import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:poolmate/app/dashboard_screen.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/constant/show_toast_dialog.dart';
import 'package:poolmate/model/user_model.dart';
import 'package:poolmate/utils/fire_store_utils.dart';
import 'package:poolmate/utils/notification_service.dart';

class InformationController extends GetxController {
  RxInt currentPage = 1.obs;

  Rx<GlobalKey<FormState>> formKey = GlobalKey<FormState>().obs;
  Rx<TextEditingController> firstNameController = TextEditingController().obs;
  Rx<TextEditingController> lastNameController = TextEditingController().obs;
  Rx<TextEditingController> emailController = TextEditingController().obs;
  Rx<TextEditingController> phoneNumberController = TextEditingController().obs;
  Rx<TextEditingController> dateOfBirthController = TextEditingController().obs;
  
  // Added controllers for occupation and address
  RxString occupationType = "Working".obs;
  Rx<TextEditingController> addressController = TextEditingController().obs;

  Rx<TextEditingController> countryCode = TextEditingController(text: "+91").obs;
  RxString loginType = "".obs;
  final ImagePicker imagePicker = ImagePicker();
  RxString profileImage = "".obs;

  RxString preAddressOfName = "Mr.".obs;

  @override
  void onInit() {
    getArgument();
    super.onInit();
  }

  Rx<UserModel> userModel = UserModel().obs;

  getArgument() async {
    dynamic argumentData = Get.arguments;
    if (argumentData != null) {
      userModel.value = argumentData['userModel'];
      loginType.value = userModel.value.loginType.toString();
      if (loginType.value == Constant.phoneLoginType) {
        phoneNumberController.value.text = userModel.value.phoneNumber.toString();
        countryCode.value.text = userModel.value.countryCode.toString();
      } else {
        emailController.value.text = userModel.value.email ?? "";
        firstNameController.value.text = userModel.value.firstName ?? "";
        lastNameController.value.text = userModel.value.lastName ?? "";
      }
      
      // Load occupation and address if available in user model
      if (userModel.value.occupation != null) {
        occupationType.value = userModel.value.occupation!;
      }
      if (userModel.value.address != null) {
        addressController.value.text = userModel.value.address!;
      }
    }
    update();
  }

  createAccount() async {
    String fcmToken = await NotificationService.getToken();
    if (profileImage.value.isNotEmpty) {
      profileImage.value = await Constant.uploadUserImageToFireStorage(
        File(profileImage.value),
        "profileImage/${FireStoreUtils.getCurrentUid()}",
        File(profileImage.value).path.split('/').last,
      );
    }
    ShowToastDialog.showLoader("Please wait...".tr);
    UserModel userModelData = userModel.value;
    userModelData.firstName = firstNameController.value.text;
    userModelData.lastName = lastNameController.value.text;
    userModelData.email = emailController.value.text;
    userModelData.countryCode = countryCode.value.text;
    userModelData.phoneNumber = phoneNumberController.value.text;
    userModelData.profilePic = profileImage.value;
    userModelData.fcmToken = fcmToken;
    userModelData.createdAt = Timestamp.now();
    userModelData.isActive = true;
    userModelData.isVerify = false;
    userModelData.gender = preAddressOfName.value;
    userModelData.dateOfBirth = dateOfBirthController.value.text;
    
    // Save occupation and address data
    userModelData.occupation = occupationType.value;
    userModelData.address = addressController.value.text;

    await FireStoreUtils.updateUser(userModelData).then((value) {
      ShowToastDialog.closeLoader();
      if (value == true) {
        Get.offAll(const DashBoardScreen());
      }
    });
  }

  Future pickFile({required ImageSource source}) async {
    try {
      XFile? image = await imagePicker.pickImage(source: source);
      if (image == null) return;
      Get.back();
      profileImage.value = image.path;
    } on PlatformException catch (e) {
      ShowToastDialog.showToast("${"failed_to_pick".tr} : \n $e");
    }
  }
}