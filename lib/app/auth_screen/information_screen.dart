import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_maps_place_picker_mb/google_maps_place_picker.dart';
import 'package:intl/intl.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/constant/show_toast_dialog.dart';
import 'package:poolmate/controller/information_controller.dart';
import 'package:poolmate/model/map/city_list_model.dart';
import 'package:poolmate/model/map/geometry.dart';
import 'package:poolmate/model/map/place_picker_model.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:poolmate/themes/responsive.dart';
import 'package:poolmate/themes/round_button_fill.dart';
import 'package:poolmate/themes/text_field_widget.dart';
import 'package:poolmate/utils/dark_theme_provider.dart';
import 'package:poolmate/widgets/google_map_search_place.dart';
import 'package:provider/provider.dart';

class InformationScreen extends StatelessWidget {
  const InformationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    return GetX(
      init: InformationController(),
      builder: (controller) {
        return Scaffold(
          appBar: AppBar(
            backgroundColor: themeChange.getThem()
                ? AppThemeData.grey900
                : AppThemeData.grey50,
            centerTitle: true,
            leading: InkWell(
                onTap: () {
                  if (controller.currentPage.value == 1) {
                    Get.back();
                  } else {
                    controller.currentPage.value -= 1;
                  }
                },
                child: const Icon(Icons.arrow_back_outlined)),
            title: Text(
              "Finishing Sign up".tr,
              style: TextStyle(
                  color: themeChange.getThem()
                      ? AppThemeData.grey100
                      : AppThemeData.grey800,
                  fontFamily: AppThemeData.semiBold,
                  fontSize: 16),
            ),
          ),
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Column(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Step ${controller.currentPage.value} of 5",
                        style: TextStyle(
                            fontSize: 14,
                            color: themeChange.getThem()
                                ? AppThemeData.grey300
                                : AppThemeData.grey600,
                            fontFamily: AppThemeData.medium),
                      ),
                      const SizedBox(
                        height: 10,
                      ),
                      LinearProgressIndicator(
                        backgroundColor: themeChange.getThem()
                            ? AppThemeData.grey700
                            : AppThemeData.grey200,
                        valueColor: AlwaysStoppedAnimation<Color>(
                            AppThemeData.primary300),
                        borderRadius:
                            const BorderRadius.all(Radius.circular(10)),
                        value: controller.currentPage.value / 5,
                      ),
                      const SizedBox(
                        height: 42,
                      ),
                      controller.currentPage.value == 1
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "What's your name?".tr,
                                  style: TextStyle(
                                    fontSize: 20,
                                    color: themeChange.getThem()
                                        ? AppThemeData.grey50
                                        : AppThemeData.grey900,
                                    fontFamily: AppThemeData.semiBold,
                                  ),
                                ),
                                const SizedBox(
                                  height: 20,
                                ),
                                TextFieldWidget(
                                  hintText: 'Enter your first name'.tr,
                                  controller:
                                      controller.firstNameController.value,
                                ),
                                TextFieldWidget(
                                  hintText: 'Enter your last name'.tr,
                                  controller:
                                      controller.lastNameController.value,
                                ),
                                Text(
                                  "Enter the same as on your government ID.".tr,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: themeChange.getThem()
                                        ? AppThemeData.grey200
                                        : AppThemeData.grey700,
                                    fontFamily: AppThemeData.regular,
                                  ),
                                ),
                              ],
                            )
                          : controller.currentPage.value == 2
                              ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "What's your ${controller.loginType.value != Constant.phoneLoginType ? "phone number?" : "email address?"}",
                                      style: TextStyle(
                                        fontSize: 20,
                                        color: themeChange.getThem()
                                            ? AppThemeData.grey50
                                            : AppThemeData.grey900,
                                        fontFamily: AppThemeData.semiBold,
                                      ),
                                    ),
                                    const SizedBox(
                                      height: 20,
                                    ),
                                    controller.loginType.value !=
                                            Constant.phoneLoginType
                                        ? Container(
  width: Responsive.width(100, context),
  decoration: BoxDecoration(
    color: themeChange.getThem()
        ? AppThemeData.grey800
        : AppThemeData.grey100,
    borderRadius: const BorderRadius.all(Radius.circular(10)),
  ),
  padding: const EdgeInsets.symmetric(horizontal: 12),
  child: Row(
    children: [
      SizedBox(
        width: 100, // 👈 Give fixed width for CountryCodePicker
        child: CountryCodePicker(
          onChanged: (value) {},
            initialSelection: 'US',
  favorite: ['+1', 'US'], 
          dialogTextStyle: TextStyle(
            color: themeChange.getThem()
                ? AppThemeData.grey50
                : AppThemeData.grey900,
            fontWeight: FontWeight.w500,
            fontFamily: AppThemeData.medium,
          ),
          dialogBackgroundColor: themeChange.getThem()
              ? AppThemeData.grey700
              : AppThemeData.grey200,
          // initialSelection: controller.countryCode.value.text,
          comparator: (a, b) => b.name!.compareTo(a.name.toString()),
          alignLeft: true,
          flagDecoration: const BoxDecoration(
            borderRadius: BorderRadius.all(Radius.circular(2)),
          ),
          textStyle: TextStyle(
            fontSize: 14,
            color: themeChange.getThem()
                ? AppThemeData.grey50
                : AppThemeData.grey900,
            fontFamily: AppThemeData.medium,
          ),
          searchDecoration: InputDecoration(
            iconColor: themeChange.getThem()
                ? AppThemeData.grey50
                : AppThemeData.grey900,
          ),
          searchStyle: TextStyle(
            color: themeChange.getThem()
                ? AppThemeData.grey50
                : AppThemeData.grey900,
            fontWeight: FontWeight.w500,
            fontFamily: AppThemeData.medium,
          ),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: TextField(
          controller: controller.phoneNumberController.value,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            hintText: 'Enter phone number',
            border: InputBorder.none,
          ),
          style: TextStyle(
            color: themeChange.getThem()
                ? AppThemeData.grey50
                : AppThemeData.grey900,
            fontFamily: AppThemeData.medium,
          ),
        ),
      ),
    ],
  ),
)

                                        : TextFieldWidget(
                                            hintText:
                                                'Enter your email address'.tr,
                                            controller: controller
                                                .emailController.value,
                                          ),
                                  ],
                                )
                              : controller.currentPage.value == 3
                                  ? Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "What's your date of birth?".tr,
                                          style: TextStyle(
                                            fontSize: 20,
                                            color: themeChange.getThem()
                                                ? AppThemeData.grey50
                                                : AppThemeData.grey900,
                                            fontFamily: AppThemeData.semiBold,
                                          ),
                                        ),
                                        const SizedBox(
                                          height: 20,
                                        ),
                                   InkWell(
  onTap: () async {
    await Constant.selectPastDate(context)
      .then((value) {
        if (value != null) {
          controller.dateOfBirthController.value.text =
              DateFormat('MM/dd/yyyy').format(value);
        }
      });
  },
  child: TextFieldWidget(
    hintText: 'MM/DD/YYYY',
    controller: controller.dateOfBirthController.value,
    enable: false,
  ),
),     Text(
                                          "Enter the same DOB  as on your government ID."
                                              .tr,
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: themeChange.getThem()
                                                ? AppThemeData.grey200
                                                : AppThemeData.grey700,
                                            fontFamily: AppThemeData.regular,
                                          ),
                                        ),
                                      ],
                                    )
                                  : controller.currentPage.value == 4
                                      ? Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              "How would you like to be addressed?"
                                                  .tr,
                                              style: TextStyle(
                                                fontSize: 20,
                                                color: themeChange.getThem()
                                                    ? AppThemeData.grey50
                                                    : AppThemeData.grey900,
                                                fontFamily:
                                                    AppThemeData.semiBold,
                                              ),
                                            ),
                                            const SizedBox(
                                              height: 20,
                                            ),
                                            Container(
                                              padding: const EdgeInsets.all(10),
                                              decoration: BoxDecoration(
                                                  color: themeChange.getThem()
                                                      ? AppThemeData.grey800
                                                      : AppThemeData.grey100,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          10)),
                                              child: Column(
                                                children: [
                                                  InkWell(
                                                    onTap: () {
                                                      controller
                                                          .preAddressOfName
                                                          .value = "Mr.";
                                                    },
                                                    child: Row(
                                                      children: [
                                                        Expanded(
                                                            child: Text(
                                                          "Mr.".tr,
                                                          style: TextStyle(
                                                            fontSize: 14,
                                                            color: themeChange
                                                                    .getThem()
                                                                ? AppThemeData
                                                                    .grey50
                                                                : AppThemeData
                                                                    .grey900,
                                                            fontFamily:
                                                                AppThemeData
                                                                    .medium,
                                                          ),
                                                        )),
                                                        Radio(
                                                          value: "Mr.",
                                                          groupValue: controller
                                                              .preAddressOfName
                                                              .value,
                                                          activeColor:
                                                              AppThemeData
                                                                  .primary300,
                                                          onChanged: (value) {
                                                            controller
                                                                .preAddressOfName
                                                                .value = "Mr.";
                                                          },
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  InkWell(
                                                    onTap: () {
                                                      controller
                                                          .preAddressOfName
                                                          .value = "Ms./Mrs.";
                                                    },
                                                    child: Row(
                                                      children: [
                                                        Expanded(
                                                            child: Text(
                                                          "Ms./Mrs.".tr,
                                                          style: TextStyle(
                                                            fontSize: 14,
                                                            color: themeChange
                                                                    .getThem()
                                                                ? AppThemeData
                                                                    .grey50
                                                                : AppThemeData
                                                                    .grey900,
                                                            fontFamily:
                                                                AppThemeData
                                                                    .medium,
                                                          ),
                                                        )),
                                                        Radio(
                                                          value: "Ms./Mrs.",
                                                          groupValue: controller
                                                              .preAddressOfName
                                                              .value,
                                                          activeColor:
                                                              AppThemeData
                                                                  .primary300,
                                                          onChanged: (value) {
                                                            controller
                                                                .preAddressOfName
                                                                .value = "Ms./Mrs.";
                                                          },
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  InkWell(
                                                    onTap: () {
                                                      controller
                                                              .preAddressOfName
                                                              .value =
                                                          "I'd rather not say";
                                                    },
                                                    child: Row(
                                                      children: [
                                                        Expanded(
                                                            child: Text(
                                                          "I'd rather not say"
                                                              .tr,
                                                          style: TextStyle(
                                                            fontSize: 14,
                                                            color: themeChange
                                                                    .getThem()
                                                                ? AppThemeData
                                                                    .grey50
                                                                : AppThemeData
                                                                    .grey900,
                                                            fontFamily:
                                                                AppThemeData
                                                                    .medium,
                                                          ),
                                                        )),
                                                        Radio(
                                                          value:
                                                              "I'd rather not say",
                                                          groupValue: controller
                                                              .preAddressOfName
                                                              .value,
                                                          activeColor:
                                                              AppThemeData
                                                                  .primary300,
                                                          onChanged: (value) {
                                                            controller
                                                                    .preAddressOfName
                                                                    .value =
                                                                "I'd rather not say";
                                                          },
                                                        ),
                                                      ],
                                                    ),
                                                  )
                                                ],
                                              ),
                                            ),
                                          ],
                                        )
                                      : controller.currentPage.value == 5
                                          ? Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  "What's your occupation?".tr,
                                                  style: TextStyle(
                                                    fontSize: 20,
                                                    color: themeChange.getThem()
                                                        ? AppThemeData.grey50
                                                        : AppThemeData.grey900,
                                                    fontFamily:
                                                        AppThemeData.semiBold,
                                                  ),
                                                ),
                                                const SizedBox(
                                                  height: 20,
                                                ),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.all(10),
                                                  decoration: BoxDecoration(
                                                      color: themeChange
                                                              .getThem()
                                                          ? AppThemeData.grey800
                                                          : AppThemeData
                                                              .grey100,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              10)),
                                                  child: Column(
                                                    children: [
                                                      InkWell(
                                                        onTap: () {
                                                          controller
                                                              .occupationType
                                                              .value = "Working";
                                                        },
                                                        child: Row(
                                                          children: [
                                                            Expanded(
                                                                child: Text(
                                                              "Working".tr,
                                                              style: TextStyle(
                                                                fontSize: 14,
                                                                color: themeChange
                                                                        .getThem()
                                                                    ? AppThemeData
                                                                        .grey50
                                                                    : AppThemeData
                                                                        .grey900,
                                                                fontFamily:
                                                                    AppThemeData
                                                                        .medium,
                                                              ),
                                                            )),
                                                            Radio(
                                                              value: "Working",
                                                              groupValue: controller
                                                                  .occupationType
                                                                  .value,
                                                              activeColor:
                                                                  AppThemeData
                                                                      .primary300,
                                                              onChanged:
                                                                  (value) {
                                                                controller
                                                                        .occupationType
                                                                        .value =
                                                                    "Working";
                                                              },
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      InkWell(
                                                        onTap: () {
                                                          controller
                                                              .occupationType
                                                              .value = "Student";
                                                        },
                                                        child: Row(
                                                          children: [
                                                            Expanded(
                                                                child: Text(
                                                              "Student".tr,
                                                              style: TextStyle(
                                                                fontSize: 14,
                                                                color: themeChange
                                                                        .getThem()
                                                                    ? AppThemeData
                                                                        .grey50
                                                                    : AppThemeData
                                                                        .grey900,
                                                                fontFamily:
                                                                    AppThemeData
                                                                        .medium,
                                                              ),
                                                            )),
                                                            Radio(
                                                              value: "Student",
                                                              groupValue: controller
                                                                  .occupationType
                                                                  .value,
                                                              activeColor:
                                                                  AppThemeData
                                                                      .primary300,
                                                              onChanged:
                                                                  (value) {
                                                                controller
                                                                        .occupationType
                                                                        .value =
                                                                    "Student";
                                                              },
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      InkWell(
                                                        onTap: () {
                                                          controller
                                                              .occupationType
                                                              .value = "Other";
                                                        },
                                                        child: Row(
                                                          children: [
                                                            Expanded(
                                                                child: Text(
                                                              "Other".tr,
                                                              style: TextStyle(
                                                                fontSize: 14,
                                                                color: themeChange
                                                                        .getThem()
                                                                    ? AppThemeData
                                                                        .grey50
                                                                    : AppThemeData
                                                                        .grey900,
                                                                fontFamily:
                                                                    AppThemeData
                                                                        .medium,
                                                              ),
                                                            )),
                                                            Radio(
                                                              value: "Other",
                                                              groupValue: controller
                                                                  .occupationType
                                                                  .value,
                                                              activeColor:
                                                                  AppThemeData
                                                                      .primary300,
                                                              onChanged:
                                                                  (value) {
                                                                controller
                                                                        .occupationType
                                                                        .value =
                                                                    "Other";
                                                              },
                                                            ),
                                                          ],
                                                        ),
                                                      )
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(
                                                  height: 20,
                                                ),
                                                if (controller
                                                        .occupationType.value ==
                                                    "Working")
                                                  LocationPickerField(
                                                    controller: controller
                                                        .addressController
                                                        .value,
                                                    hintText:
                                                        'Enter Working Location',
                                                    onLocationSelected: (city) {
                                                      controller
                                                              .addressController
                                                              .value
                                                              .text =
                                                          city.name ?? '';
                                                    },
                                                  ),
                                                if (controller
                                                        .occupationType.value ==
                                                    "Student")
                                                  LocationPickerField(
                                                    controller: controller
                                                        .addressController
                                                        .value,
                                                    hintText:
                                                        'Enter College/University Location',
                                                    onLocationSelected: (city) {
                                                      controller
                                                              .addressController
                                                              .value
                                                              .text =
                                                          city.name ?? '';
                                                    },
                                                  ),
                                                if (controller
                                                        .occupationType.value ==
                                                    "Other")
                                                  LocationPickerField(
                                                    controller: controller
                                                        .addressController
                                                        .value,
                                                    hintText:
                                                        'Enter Other Location',
                                                    onLocationSelected: (city) {
                                                      controller
                                                              .addressController
                                                              .value
                                                              .text =
                                                          city.name ?? '';
                                                    },
                                                  ),
                                              ],
                                            )
                                          : const SizedBox()
                    ],
                  ),
                ),
                RoundedButtonFill(
                  title: controller.currentPage.value == 5
                      ? "Finish".tr
                      : "Next".tr,
                  color: AppThemeData.primary300,
                  textColor: AppThemeData.grey50,
                  onPress: () {
                    if (controller.currentPage.value != 5) {
                      if (controller.currentPage.value == 1) {
                        if (controller.firstNameController.value.text.isEmpty) {
                          ShowToastDialog.showToast(
                              "Please enter first name".tr);
                        } else if (controller
                            .lastNameController.value.text.isEmpty) {
                          ShowToastDialog.showToast(
                              "Please enter last name".tr);
                        } else {
                          controller.currentPage.value += 1;
                        }
                      } else if (controller.currentPage.value == 2) {
                        if (controller.loginType.value !=
                            Constant.phoneLoginType) {
                          if (controller
                              .phoneNumberController.value.text.isEmpty) {
                            ShowToastDialog.showToast(
                                "Please enter phone number".tr);
                          } else {
                            controller.currentPage.value += 1;
                          }
                        } else {
                          if (controller.emailController.value.text.isEmpty) {
                            ShowToastDialog.showToast(
                                "Please enter email adders".tr);
                          } else if (Constant.validateEmail(
                                  controller.emailController.value.text) ==
                              false) {
                            ShowToastDialog.showToast(
                                "Please enter valid email address".tr);
                          } else {
                            controller.currentPage.value += 1;
                          }
                        }
                      } else if (controller.currentPage.value == 3) {
                        if (controller
                            .dateOfBirthController.value.text.isEmpty) {
                          ShowToastDialog.showToast(
                              "Please select date of birth".tr);
                        } else {
                          controller.currentPage.value += 1;
                        }
                      } else if (controller.currentPage.value == 4) {
                        controller.currentPage.value += 1;
                      }
                    } else {
                      // Add validation for occupation and address if needed
                      if (controller.occupationType.value == "Working" ||
                          controller.occupationType.value == "Student") {
                        if (controller.addressController.value.text.isEmpty) {
                          ShowToastDialog.showToast(
                              "Please enter your location".tr);
                        } else {
                          controller.createAccount();
                        }
                      } else {
                        // For "Other" type, address is optional
                        controller.createAccount();
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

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

    return InkWell(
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
                      location:
                          Location.fromJson(result.geometry!.location.toJson()),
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
          color: themeChange.getThem()
              ? AppThemeData.grey50
              : AppThemeData.grey900,
          fontFamily: AppThemeData.medium,
        ),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: hintText.tr,
          enabled: false,
          prefixIcon: Padding(
            padding: const EdgeInsets.all(12),
            child: SvgPicture.asset("assets/icons/ic_source.svg"),
          ),
          hintStyle: TextStyle(
            fontSize: 16,
            color: themeChange.getThem()
                ? AppThemeData.grey700
                : AppThemeData.grey700,
            fontFamily: AppThemeData.medium,
          ),
        ),
      ),
    );
  }
}
