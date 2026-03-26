import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/constant/show_toast_dialog.dart';
import 'package:poolmate/model/user_model.dart';
import 'package:poolmate/model/map/city_list_model.dart';
import 'package:poolmate/utils/fire_store_utils.dart';

class EditProfileController extends GetxController {
  RxBool isLoading = true.obs;
  Rx<UserModel> userModel = UserModel().obs;

  // Text controllers
  Rx<TextEditingController> firstNameController = TextEditingController().obs;
  Rx<TextEditingController> lastNameController = TextEditingController().obs;
  Rx<TextEditingController> emailController = TextEditingController().obs;
  Rx<TextEditingController> phoneNumberController = TextEditingController().obs;
  Rx<TextEditingController> dateOfBirthController = TextEditingController().obs;
  Rx<TextEditingController> bioController = TextEditingController().obs;
  Rx<TextEditingController> addressController = TextEditingController().obs;
  Rx<TextEditingController> countryCodeController = TextEditingController(text: "+91").obs;
  
  // Radio button selections
  RxString preAddressOfName = "Mr.".obs;
  RxString occupationType = "Working".obs;
  
  // Selected location data
  Rx<CityModel?> selectedCity = Rx<CityModel?>(null);

  @override
  void onInit() {
    getData();
    super.onInit();
  }

  getData() async {
    await FireStoreUtils.getUserProfile(FireStoreUtils.getCurrentUid()).then((value) {
      if (value != null) {
        userModel.value = value;
        firstNameController.value.text = userModel.value.firstName.toString();
        lastNameController.value.text = userModel.value.lastName.toString();
        emailController.value.text = userModel.value.email.toString();
        phoneNumberController.value.text = userModel.value.phoneNumber.toString();
        dateOfBirthController.value.text = userModel.value.dateOfBirth.toString();
        bioController.value.text = userModel.value.bio.toString();
        countryCodeController.value.text = userModel.value.countryCode.toString();
        profileImage.value = userModel.value.profilePic.toString();
        preAddressOfName.value = userModel.value.gender.toString();
        
        // Set occupation type based on saved value or default to "Working"
        if (userModel.value.occupation != null && userModel.value.occupation!.isNotEmpty) {
          occupationType.value = userModel.value.occupation.toString();
        } else {
          occupationType.value = "Working";
        }
        
        // Set address if available
        if (userModel.value.address != null && userModel.value.address!.isNotEmpty) {
          addressController.value.text = userModel.value.address.toString();
        }
      }
    });

    isLoading.value = false;
  }

  saveData() async {
    ShowToastDialog.showLoader("Please wait...");
    
    if (Constant().hasValidUrl(profileImage.value) == false && profileImage.value.isNotEmpty) {
      profileImage.value = await Constant.uploadUserImageToFireStorage(
        File(profileImage.value),
        "profileImage/${FireStoreUtils.getCurrentUid()}",
        File(profileImage.value).path.split('/').last,
      );
    }

    userModel.value.firstName = firstNameController.value.text;
    userModel.value.lastName = lastNameController.value.text;
    userModel.value.dateOfBirth = dateOfBirthController.value.text;
    userModel.value.bio = bioController.value.text;
    userModel.value.profilePic = profileImage.value;
    userModel.value.gender = preAddressOfName.value;
    
    // Save occupation type directly (Working, Student, Other)
    userModel.value.occupation = occupationType.value;
    
    // Save address from addressController
    userModel.value.address = addressController.value.text;
    
    // If we have a selectedCity with coordinates, save them too (assuming model supports it)
    // if (selectedCity.value != null && userModel.value.locationMeta != null) {
    //   userModel.value.locationMeta!.latitude = selectedCity.value!.geometry.location.lat.toString();
    //   userModel.value.locationMeta!.longitude = selectedCity.value!.geometry.location.lng.toString();
    // }

    await FireStoreUtils.updateUser(userModel.value).then((value) {
      ShowToastDialog.closeLoader();
      Get.back(result: true);
    });
  }

  // Handle location selection
  void updateSelectedLocation(CityModel city) {
    selectedCity.value = city;
    addressController.value.text = city.name ?? '';
  }

  final ImagePicker _imagePicker = ImagePicker();
  RxString profileImage = "".obs;

  Future pickFile({required ImageSource source}) async {
    try {
      XFile? image = await _imagePicker.pickImage(source: source);
      if (image == null) return;
      Get.back();
      profileImage.value = image.path;
    } on PlatformException catch (e) {
      ShowToastDialog.showToast("${"failed_to_pick".tr} : \n $e");
    }
  }
}