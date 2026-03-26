import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_maps_place_picker_mb/google_maps_place_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/controller/edit_profile_controller.dart';
import 'package:poolmate/model/map/city_list_model.dart';
import 'package:poolmate/model/map/geometry.dart';
import 'package:poolmate/model/map/place_picker_model.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:poolmate/themes/responsive.dart';
import 'package:poolmate/themes/round_button_fill.dart';
import 'package:poolmate/themes/text_field_widget.dart';
import 'package:poolmate/utils/dark_theme_provider.dart';
import 'package:poolmate/utils/network_image_widget.dart';
import 'package:poolmate/widgets/google_map_search_place.dart';
import 'package:provider/provider.dart';

class EditProfileScreen extends StatelessWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    return GetX(
        init: EditProfileController(),
        builder: (controller) {
          return Scaffold(
            appBar: AppBar(
              backgroundColor: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
              centerTitle: false,
              automaticallyImplyLeading: false,
              titleSpacing: 0,
              leading: InkWell(
                onTap: () {
                  Get.back();
                },
                child: Icon(
                  Icons.chevron_left_outlined,
                  color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
                ),
              ),
              title: GestureDetector(
                onTap: () {
                  print('printign this constroller data as ${controller.userModel.value.firstName}');
                  print('printign this constroller data as ${controller.userModel.value.lastName}');
                  print('printign this constroller data as ${controller.userModel.value.occupation}'); 
                  print('printign this constroller data as ${controller.userModel.value.address}');
                  print('printign this constroller data as ${controller.userModel.value.dateOfBirth}');
                  print('printign this constroller data as ${controller.userModel.value.bio}');
                },
                child: Text(
                  "Edit Profile".tr,
                  style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800, fontFamily: AppThemeData.bold, fontSize: 18),
                ),
              ),
              elevation: 0,
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(4.0),
                child: Container(
                  color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200,
                  height: 4.0,
                ),
              ),
            ),
            body: controller.isLoading.value
                ? Constant.loader()
                : SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Stack(
                                children: [
                                  controller.profileImage.isEmpty
                                      ? ClipRRect(
                                          borderRadius: BorderRadius.circular(60),
                                          child: Image.asset(
                                            Constant.userPlaceHolder,
                                            height: Responsive.width(24, context),
                                            width: Responsive.width(24, context),
                                            fit: BoxFit.cover,
                                          ),
                                        )
                                      : Constant().hasValidUrl(controller.profileImage.value) == false
                                          ? ClipRRect(
                                              borderRadius: BorderRadius.circular(60),
                                              child: Image.file(
                                                File(controller.profileImage.value),
                                                height: Responsive.width(24, context),
                                                width: Responsive.width(24, context),
                                                fit: BoxFit.cover,
                                              ),
                                            )
                                          : ClipRRect(
                                              borderRadius: BorderRadius.circular(60),
                                              child: NetworkImageWidget(
                                                fit: BoxFit.cover,
                                                imageUrl: controller.userModel.value.profilePic.toString(),
                                                height: Responsive.width(24, context),
                                                width: Responsive.width(24, context),
                                              ),
                                            ),
                                  Positioned(
                                      bottom: 0,
                                      right: 0,
                                      child: InkWell(
                                          onTap: () {
                                            buildBottomSheet(context, controller);
                                          },
                                          child: SvgPicture.asset("assets/icons/ic_edit.svg")))
                                ],
                              ),
                              const SizedBox(
                                height: 10,
                              ),
                              TextFieldWidget(
                                hintText: 'Enter your first name'.tr,
                                controller: controller.firstNameController.value,
                                title: 'First name'.tr,
                              ),
                              TextFieldWidget(
                                hintText: 'Enter your last name'.tr,
                                controller: controller.lastNameController.value,
                                title: 'Last name'.tr,
                              ),
                              // Updated occupation section with radio buttons
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: themeChange.getThem() ? AppThemeData.grey800 : AppThemeData.grey100, 
                                  borderRadius: BorderRadius.circular(10)),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "What's your occupation?".tr,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
                                        fontFamily: AppThemeData.semiBold,
                                      ),
                                    ),
                                    const SizedBox(
                                      height: 10,
                                    ),
                                    InkWell(
                                      onTap: () {
                                        controller.occupationType.value = "Working";
                                      },
                                      child: Row(
                                        children: [
                                          Expanded(
                                              child: Text(
                                            "Working".tr,
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
                                              fontFamily: AppThemeData.medium,
                                            ),
                                          )),
                                          Radio(
                                            value: "Working",
                                            groupValue: controller.occupationType.value,
                                            activeColor: AppThemeData.primary300,
                                            onChanged: (value) {
                                              controller.occupationType.value = "Working";
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () {
                                        controller.occupationType.value = "Student";
                                      },
                                      child: Row(
                                        children: [
                                          Expanded(
                                              child: Text(
                                            "Student".tr,
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
                                              fontFamily: AppThemeData.medium,
                                            ),
                                          )),
                                          Radio(
                                            value: "Student",
                                            groupValue: controller.occupationType.value,
                                            activeColor: AppThemeData.primary300,
                                            onChanged: (value) {
                                              controller.occupationType.value = "Student";
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () {
                                        controller.occupationType.value = "Other";
                                      },
                                      child: Row(
                                        children: [
                                          Expanded(
                                              child: Text(
                                            "Other".tr,
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
                                              fontFamily: AppThemeData.medium,
                                            ),
                                          )),
                                          Radio(
                                            value: "Other",
                                            groupValue: controller.occupationType.value,
                                            activeColor: AppThemeData.primary300,
                                            onChanged: (value) {
                                              controller.occupationType.value = "Other";
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(
                                height: 16,
                              ),
                              // Location picker based on occupation type
                              if (controller.occupationType.value == "Working")
                                LocationPickerField(
                                  controller: controller.addressController.value,
                                  hintText: 'Enter Working Location',
                                  onLocationSelected: (city) {
                                    controller.addressController.value.text = city.name ?? '';
                                  },
                                ),
                              if (controller.occupationType.value == "Student")
                                LocationPickerField(
                                  controller: controller.addressController.value,
                                  hintText: 'Enter College/University Location',
                                  onLocationSelected: (city) {
                                    controller.addressController.value.text = city.name ?? '';
                                  },
                                ),
                              if (controller.occupationType.value == "Other")
                                LocationPickerField(
                                  controller: controller.addressController.value,
                                  hintText: 'Enter Other Location',
                                  onLocationSelected: (city) {
                                    controller.addressController.value.text = city.name ?? '';
                                  },
                                ),
                              InkWell(
                                onTap: () async {
                                  await Constant.selectPastDate(context).then((value) {
                                    if (value != null) {
                                      controller.dateOfBirthController.value.text = DateFormat('MMMM dd,yyyy').format(value);
                                    }
                                  });
                                },
                                child: TextFieldWidget(
                                  hintText: 'Enter your date of Birth'.tr,
                                  controller: controller.dateOfBirthController.value,
                                  title: 'Date of birth'.tr,
                                  suffix: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: SvgPicture.asset('assets/icons/ic_calender.svg'),
                                  ),
                                  enable: false,
                                ),
                              ),
                              TextFieldWidget(
                                hintText: 'Bio'.tr,
                                controller: controller.bioController.value,
                                title: 'Bio'.tr,
                                maxLine: 5,
                              ),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(color: themeChange.getThem() ? AppThemeData.grey800 : AppThemeData.grey100, borderRadius: BorderRadius.circular(10)),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "How would you like to be addressed?".tr,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
                                        fontFamily: AppThemeData.semiBold,
                                      ),
                                    ),
                                    const SizedBox(
                                      height: 10,
                                    ),
                                    InkWell(
                                      onTap: () {
                                        controller.preAddressOfName.value = "Mr.";
                                      },
                                      child: Row(
                                        children: [
                                          Expanded(
                                              child: Text(
                                            "Mr.".tr,
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
                                              fontFamily: AppThemeData.medium,
                                            ),
                                          )),
                                          Radio(
                                            value: "Mr.",
                                            groupValue: controller.preAddressOfName.value,
                                            activeColor: AppThemeData.primary300,
                                            onChanged: (value) {
                                              controller.preAddressOfName.value = "Mr.";
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () {
                                        controller.preAddressOfName.value = "Ms./Mrs.";
                                      },
                                      child: Row(
                                        children: [
                                          Expanded(
                                              child: Text(
                                            "Ms./Mrs.".tr,
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
                                              fontFamily: AppThemeData.medium,
                                            ),
                                          )),
                                          Radio(
                                            value: "Ms./Mrs.",
                                            groupValue: controller.preAddressOfName.value,
                                            activeColor: AppThemeData.primary300,
                                            onChanged: (value) {
                                              controller.preAddressOfName.value = "Ms./Mrs.";
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () {
                                        controller.preAddressOfName.value = "I'd rather not say";
                                      },
                                      child: Row(
                                        children: [
                                          Expanded(
                                              child: Text(
                                            "I'd rather not say".tr,
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
                                              fontFamily: AppThemeData.medium,
                                            ),
                                          )),
                                          Radio(
                                            value: "I'd rather not say",
                                            groupValue: controller.preAddressOfName.value,
                                            activeColor: AppThemeData.primary300,
                                            onChanged: (value) {
                                              controller.preAddressOfName.value = "I'd rather not say";
                                            },
                                          ),
                                        ],
                                      ),
                                    )
                                  ],
                                ),
                              )
                            ],
                          ),
                        ),
                        PreferredSize(
                          preferredSize: const Size.fromHeight(4.0),
                          child: Container(
                            color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200,
                            height: 4.0,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.start,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Contact Information".tr,
                                style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800, fontFamily: AppThemeData.bold, fontSize: 16),
                              ),
                              const SizedBox(
                                height: 10,
                              ),
                              TextFieldWidget(
                                hintText: 'Email ID'.tr,
                                controller: controller.emailController.value,
                                title: 'Email ID'.tr,
                                enable: false,
                              ),
                              TextFieldWidget(
                                hintText: 'Region'.tr,
                                controller: controller.countryCodeController.value,
                                title: 'Region'.tr,
                                enable: false,
                              ),
                              TextFieldWidget(
                                hintText: 'Phone number'.tr,
                                controller: controller.phoneNumberController.value,
                                title: 'Phone number'.tr,
                                enable: false,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
            bottomNavigationBar: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PreferredSize(
                  preferredSize: const Size.fromHeight(4.0),
                  child: Container(
                    color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200,
                    height: 4.0,
                  ),
                ),
                Container(
                  color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: RoundedButtonFill(
                      title: "Save".tr,
                      color: AppThemeData.primary300,
                      textColor: AppThemeData.grey50,
                      onPress: () async {
                        controller.saveData();
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        });
  }

  buildBottomSheet(BuildContext context, EditProfileController controller) {
    return showModalBottomSheet(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return SizedBox(
              height: Responsive.height(22, context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 15),
                    child: Text("please select".tr,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        )),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(18.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            IconButton(
                                onPressed: () => controller.pickFile(source: ImageSource.camera),
                                icon: const Icon(
                                  Icons.camera_alt,
                                  size: 32,
                                )),
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(
                                "camera".tr,
                                style: const TextStyle(),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(18.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            IconButton(
                              onPressed: () => controller.pickFile(source: ImageSource.gallery),
                              icon: const Icon(
                                Icons.photo_library_sharp,
                                size: 32,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(
                                "gallery".tr,
                                style: const TextStyle(),
                              ),
                            ),
                          ],
                        ),
                      )
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

// Add LocationPickerField from InformationScreen
class LocationPickerField extends StatelessWidget {
  final TextEditingController controller;
  final Function(CityModel) onLocationSelected;
  final String hintText;

  const LocationPickerField({
    super.key,
    required this.controller,
    required this.onLocationSelected,
    required this.hintText,
  });

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: themeChange.getThem() ? AppThemeData.grey800 : AppThemeData.grey100,
        borderRadius: const BorderRadius.all(
          Radius.circular(10),
        ),
      ),
      child: InkWell(
        onTap: () async {
          var result = await Get.to(const GoogleMapSearchPlacesApi());
          if (result != null) {
            PlaceDetailsModel placeDetailsModel = result;
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => PlacePicker(
                  apiKey: 'AIzaSyDqPIbaiGa0QfKFCaHTxMEixVroDmfUsq4',
                  onPlacePicked: (result) {
                    Get.back();
                    final city = CityModel(
                      name: result.formattedAddress.toString(),
                      placeId: result.placeId.toString(),
                      geometry: Geometry(
                        location: Location.fromJson(result.geometry!.location.toJson()),
                      ),
                    );
                    controller.text = result.formattedAddress.toString();
                    onLocationSelected(city);
                  },
                  initialPosition: LatLng(
                    placeDetailsModel.result!.geometry!.location!.lat!,
                    placeDetailsModel.result!.geometry!.location!.lng!,
                  ),
                  useCurrentLocation: false,
                  selectInitialPosition: true,
                  usePinPointingSearch: true,
                  usePlaceDetailSearch: true,
                  zoomGesturesEnabled: true,
                  zoomControlsEnabled: true,
                  resizeToAvoidBottomInset: false,
                ),
              ),
            );
          }
        },
        child: TextFormField(
          controller: controller,
          style: TextStyle(
            fontSize: 16,
            color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
            fontFamily: AppThemeData.medium,
          ),
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: hintText.tr,
            enabled: false,
            contentPadding: const EdgeInsets.all(16),
            prefixIcon: Padding(
              padding: const EdgeInsets.all(12),
              child: SvgPicture.asset("assets/icons/ic_source.svg"),
            ),
            hintStyle: TextStyle(
              fontSize: 16,
              color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey700,
              fontFamily: AppThemeData.medium,
            ),
          ),
        ),
      ),
    );
  }
}