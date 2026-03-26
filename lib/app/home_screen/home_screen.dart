// home_screen.dart
import 'package:bottom_picker/bottom_picker.dart';
import 'package:carousel_slider/carousel_options.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_maps_place_picker_mb/google_maps_place_picker.dart';
import 'package:intl/intl.dart';
import 'package:poolmate/app/add_vehicle/add_vehicle_screen.dart';
import 'package:poolmate/app/add_your_ride/step_one_routes_screen.dart';
import 'package:poolmate/app/home_screen/datepicker_screen.dart';
import 'package:poolmate/app/offer_ride/widgets/recurring_ride_selector.dart';
import 'package:poolmate/app/home_screen/view_all_search_screen.dart';
import 'package:poolmate/app/verification_screen/verification_screen.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/constant/show_toast_dialog.dart';
import 'package:poolmate/controller/add_your_ride_controller.dart';
import 'package:poolmate/controller/home_controller.dart';
import 'package:poolmate/model/map/city_list_model.dart';
import 'package:poolmate/model/map/geometry.dart';
import 'package:poolmate/model/map/place_picker_model.dart';
import 'package:poolmate/model/recent_search_model.dart';
import 'package:poolmate/model/vehicle_information_model.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:poolmate/themes/custom_dialog_box.dart';
import 'package:poolmate/themes/responsive.dart';
import 'package:poolmate/themes/round_button_fill.dart';
import 'package:poolmate/utils/dark_theme_provider.dart';
import 'package:poolmate/utils/network_image_widget.dart';
import 'package:poolmate/widgets/google_map_search_place.dart';
import 'package:provider/provider.dart';
import 'dart:developer';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    // Initialize the AddYourRideController here to be available for the OfferPool section
    Get.put(AddYourRideController());

    final commonInputDecoration = InputDecoration(
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      border: InputBorder.none,
      hintStyle: TextStyle(
        fontSize: 14,
        color:
            themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey700,
        fontFamily: AppThemeData.medium,
      ),
    );
    return GetX(
      init: HomeController(),
      builder: (controller) {
        return SafeArea(
          child: Scaffold(
           appBar: controller.bannerList.isNotEmpty
              ? AppBar(
          centerTitle: true,
          backgroundColor: Colors.transparent,
          title: Image.asset(
            "assets/images/ic_logo.png", // <-- your logo path
            height: 50,        // adjust size
            fit: BoxFit.contain,
          ),
                )
              
          
                : null,
            backgroundColor: themeChange.getThem()
                ? AppThemeData.grey800
                : AppThemeData.grey100,
            body: controller.isLoading.value
                ? Constant.loader()
                : SingleChildScrollView(
                    child: Column(
                      children: [
                        Stack(
                          children: [
                            Visibility(
                              visible: controller.bannerList.isEmpty,
                              child: NetworkImageWidget(
                                filterQuality: FilterQuality.high,
                                imageUrl: themeChange.getThem()
                                    ? Constant.appBannerImageDark
                                    : Constant.appBannerImageLight,
                                fit: BoxFit.cover,
                                width: Responsive.width(100, context),
                                height: Responsive.height(50, context),
                              ),
                            ),
                            SafeArea(
                              child: Padding(
                                padding: const EdgeInsets.only(
                                  top: 10,
                                ),
                                child: Column(
                                  children: [
                                    Visibility(
                                      visible: !controller.bannerList.isNotEmpty,
                                      child: AppBar(
                                        backgroundColor: Colors.transparent,
                                        title: Text(
                                          "Poolmate".tr,
                                          style: TextStyle(
                                            color: themeChange.getThem()
                                                ? AppThemeData.grey100
                                                : AppThemeData.grey800,
                                            fontFamily: AppThemeData.semiBold,
                                            fontSize: 16,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Visibility(
                                      visible: controller.bannerList.isNotEmpty,
                                      child: CarouselSlider.builder(
                                        itemCount: controller.bannerList.length,
                                        itemBuilder: (BuildContext context,
                                            int index, int realIndex) {
                                          return ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            child: NetworkImageWidget(
                                              width:
                                                  Responsive.width(100, context),
                                              height: 120,
                                              filterQuality: FilterQuality.high,
                                              imageUrl:
                                                  controller.bannerList[index],
                                              fit: BoxFit.cover,
                                            ),
                                          );
                                        },
                                        options: CarouselOptions(
                                          enableInfiniteScroll:
                                              controller.bannerList.length == 1
                                                  ? false
                                                  : true,
                                          height: 120.0,
                                          autoPlay:
                                              controller.bannerList.length == 1
                                                  ? false
                                                  : true,
                                          autoPlayInterval:
                                              controller.bannerList.length == 1
                                                  ? const Duration(seconds: 0)
                                                  : const Duration(seconds: 3),
                                          enlargeCenterPage: true,
                                          viewportFraction: 0.9,
                                        ),
                                      ),
                                    ),
                            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 18),
              child: Obx(
                () {
                  final isFindSelected =
                      controller.selectedPoolMode.value == PoolMode.find;
                  final isOfferSelected =
                      controller.selectedPoolMode.value == PoolMode.offer;
          
                  // A reusable builder for a professional, compact button
                  Widget buildToggleButton(
                      String text, bool isSelected, VoidCallback onTap) {
                    return InkWell(
                      onTap: onTap,
                      borderRadius: BorderRadius.circular(30.0),
                      child: Container(
                        height: 42,
                        // Padding controls the button's width
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppThemeData.primary300
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(30.0),
                          border: Border.all(
                            color: isSelected
                                ? AppThemeData.primary300
                                : (themeChange.getThem()
                                    ? AppThemeData.grey700
                                    : AppThemeData.grey300),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          text,
                          style: TextStyle(
                            fontSize: 14, // Slightly smaller font
                            fontFamily: AppThemeData.medium,
                            color: isSelected
                                ? Colors.white
                                : (themeChange.getThem()
                                    ? AppThemeData.grey200
                                    : AppThemeData.grey800),
                          ),
                        ),
                      ),
                    );
                  }
          
                  return Padding(
                    padding: const EdgeInsets.only(left:  18.0),
                    child: Row(
                      // Center the buttons horizontally
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        // "Find Pool" Button
                        buildToggleButton(
                          "Find Pool".tr,
                          isFindSelected,
                          () => controller.changePoolMode(0),
                        ),
                        const SizedBox(width: 16), // Space between buttons
                        // "Offer Pool" Button
                        buildToggleButton(
                          "Offer Pool".tr,
                          isOfferSelected,
                          () => controller.changePoolMode(1),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),   // --- CONDITIONAL UI FOR "FIND POOL" ---
                                    Obx(() => Visibility(
                                          visible:
                                              controller.selectedPoolMode.value ==
                                                  PoolMode.find,
                                          child: Container(
                                            margin: EdgeInsets.only(
                                              // top:
                                              //     controller.bannerList.isNotEmpty
                                              //         ? 12
                                              //         : 0,
                                              left: 16,
                                              right: 16,
                                            ),
                                            width: Responsive.width(100, context),
                                            decoration: BoxDecoration(
                                              color: themeChange.getThem()
                                                  ? AppThemeData.grey900
                                                  : AppThemeData.grey50,
                                              borderRadius:
                                                  const BorderRadius.all(
                                                      Radius.circular(10)),
                                              border: Border.all(
                                                color: themeChange.getThem()
                                                    ? AppThemeData.grey700
                                                    : AppThemeData.grey200,
                                              ),
                                            ),
                                            child: Column(
                                              children: [
                                                Column(
                                                  children: [
                                                    SizedBox(
                                                      height: 38,
                                                      child: InkWell(
                                                        onTap: () async {
                                                          Get.to(const GoogleMapSearchPlacesApi())!
                                                              .then((value) {
                                                            if (value != null) {
                                                              PlaceDetailsModel
                                                                  placeDetailsModel =
                                                                  value;
                                                              controller
                                                                      .pickUpLocationController
                                                                      .value
                                                                      .text =
                                                                  placeDetailsModel
                                                                      .result!
                                                                      .formattedAddress
                                                                      .toString();
                                                              controller
                                                                      .pickUpLocation
                                                                      .value =
                                                                  placeDetailsModel
                                                                      .result!
                                                                      .geometry!
                                                                      .location!;
                                                            }
                                                          });
                                                        },
                                                        child: IgnorePointer(
                                                          child: TextFormField(
                                                            controller: controller
                                                                .pickUpLocationController
                                                                .value,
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
                                                            decoration:
                                                                InputDecoration(
                                                              isDense: true,
                                                              contentPadding:
                                                                  const EdgeInsets
                                                                      .symmetric(
                                                                      vertical:
                                                                          10,
                                                                      horizontal:
                                                                          8),
                                                              border: InputBorder
                                                                  .none,
                                                              hintText:
                                                                  'Enter Pickup Location'
                                                                      .tr,
                                                              prefixIcon: Padding(
                                                                padding:
                                                                    const EdgeInsets
                                                                        .all(8),
                                                                child: SvgPicture
                                                                    .asset(
                                                                        "assets/icons/ic_source.svg",
                                                                        height:
                                                                            20,
                                                                        width:
                                                                            20),
                                                              ),
                                                              hintStyle:
                                                                  TextStyle(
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
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                    const Divider(),
                                                    Container(
                                                      height: 38,
                                                      child: InkWell(
                                                        onTap: () {
                                                          Get.to(const GoogleMapSearchPlacesApi())!
                                                              .then((value) {
                                                            if (value != null) {
                                                              PlaceDetailsModel
                                                                  placeDetailsModel =
                                                                  value;
                                                              controller
                                                                      .dropLocationController
                                                                      .value
                                                                      .text =
                                                                  placeDetailsModel
                                                                      .result!
                                                                      .formattedAddress
                                                                      .toString();
                                                              controller
                                                                      .dropLocation
                                                                      .value =
                                                                  placeDetailsModel
                                                                      .result!
                                                                      .geometry!
                                                                      .location!;
                                                            }
                                                          });
                                                        },
                                                        child: IgnorePointer(
                                                          child: TextFormField(
                                                            controller: controller
                                                                .dropLocationController
                                                                .value,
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
                                                            decoration:
                                                                InputDecoration(
                                                              isDense: true,
                                                              contentPadding:
                                                                  const EdgeInsets
                                                                      .symmetric(
                                                                      vertical:
                                                                          10,
                                                                      horizontal:
                                                                          8),
                                                              border: InputBorder
                                                                  .none,
                                                              hintText:
                                                                  'Enter Drop-off Location'
                                                                      .tr,
                                                              hintStyle:
                                                                  TextStyle(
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
                                                              prefixIcon: Padding(
                                                                padding:
                                                                    const EdgeInsets
                                                                        .all(8),
                                                                child: SvgPicture
                                                                    .asset(
                                                                        "assets/icons/ic_destination.svg",
                                                                        height:
                                                                            20,
                                                                        width:
                                                                            20),
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                    const Divider(),
                                                    SizedBox(
                                                      height: 38,
                                                      child: InkWell(
                                                        onTap: () {
                                                          buildBottomSheet(
                                                              context);
                                                        },
                                                        child: IgnorePointer(
                                                          child: TextFormField(
                                                            controller: controller
                                                                .personController
                                                                .value,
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
                                                                        .medium),
                                                            decoration:
                                                                commonInputDecoration
                                                                    .copyWith(
                                                              hintText:
                                                                  'Person'.tr,
                                                              prefixIcon: Padding(
                                                                padding:
                                                                    const EdgeInsets
                                                                        .all(8),
                                                                child: SvgPicture
                                                                    .asset(
                                                                        "assets/icons/ic_user_icon.svg",
                                                                        height:
                                                                            20,
                                                                        width:
                                                                            20),
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                    const Divider(),
                                                    InkWell(
                                                      onTap: () async {
                                                        await Constant
                                                                .selectFeatureDate(
                                                                    context,
                                                                    controller
                                                                        .selectedDate
                                                                        .value)
                                                            .then((value) {
                                                          if (value != null) {
                                                            controller
                                                                .selectedDate
                                                                .value = value;
                                                            if (Constant.dateCustomizationShow(
                                                                    controller
                                                                        .selectedDate
                                                                        .value)
                                                                .toString()
                                                                .isNotEmpty) {
                                                              controller
                                                                  .dateController
                                                                  .value
                                                                  .text = Constant
                                                                      .dateCustomizationShow(
                                                                          controller
                                                                              .selectedDate
                                                                              .value)
                                                                  .toString();
                                                            } else {
                                                              controller
                                                                  .dateController
                                                                  .value
                                                                  .text = DateFormat(
                                                                      'MMMM dd,yyyy')
                                                                  .format(value);
                                                            }
                                                          }
                                                        });
                                                      },
                                                      child: TextFormField(
                                                        controller: controller
                                                            .dateController.value,
                                                        style: TextStyle(
                                                          fontSize: 14,
                                                          color: themeChange
                                                                  .getThem()
                                                              ? AppThemeData
                                                                  .grey50
                                                              : AppThemeData
                                                                  .grey900,
                                                          fontFamily:
                                                              AppThemeData.medium,
                                                        ),
                                                        decoration:
                                                            InputDecoration(
                                                          border:
                                                              InputBorder.none,
                                                          enabled: false,
                                                          hintText:
                                                              'Select date'.tr,
                                                          prefixIcon: Padding(
                                                            padding:
                                                                const EdgeInsets
                                                                    .all(12),
                                                            child: SvgPicture.asset(
                                                                "assets/icons/ic_calender.svg"),
                                                          ),
                                                          hintStyle: TextStyle(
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
                                                        ),
                                                      ),
                                                    ),
                                                    InkWell(
                                                      onTap: () async {
                                                        if (Constant
                                                                .verifyBooking ==
                                                            true) {
                                                          if (controller
                                                                  .userModel
                                                                  .value
                                                                  .isVerify ==
                                                              true) {
                                                            if (controller
                                                                .pickUpLocationController
                                                                .value
                                                                .text
                                                                .isEmpty) {
                                                              ShowToastDialog
                                                                  .showToast(
                                                                      "Please select pickup location"
                                                                          .tr);
                                                            } else if (controller
                                                                .dropLocationController
                                                                .value
                                                                .text
                                                                .isEmpty) {
                                                              ShowToastDialog
                                                                  .showToast(
                                                                      "Please select pickup location"
                                                                          .tr);
                                                            } else {
                                                              controller
                                                                  .setSearchHistory();
                                                              controller
                                                                  .searchRide();
                                                            }
                                                          } else {
                                                            showDialog(
                                                                context: context,
                                                                builder:
                                                                    (BuildContext
                                                                        context) {
                                                                  return CustomDialogBox(
                                                                    title:
                                                                        "Verification Required"
                                                                            .tr,
                                                                    descriptions:
                                                                        "You need to verify your account to continue. Please complete the verification process to access all features."
                                                                            .tr,
                                                                    positiveString:
                                                                        "Verify"
                                                                            .tr,
                                                                    negativeString:
                                                                        "Cancel"
                                                                            .tr,
                                                                    positiveClick:
                                                                        () async {
                                                                      Get.to(
                                                                          VerificationScreen());
                                                                    },
                                                                    negativeClick:
                                                                        () {
                                                                      Get.back();
                                                                    },
                                                                    img: Image
                                                                        .asset(
                                                                      'assets/images/ic_verify_image.png',
                                                                      height: 40,
                                                                      width: 40,
                                                                    ),
                                                                  );
                                                                });
                                                          }
                                                        } else {
                                                          if (controller
                                                              .pickUpLocationController
                                                              .value
                                                              .text
                                                              .isEmpty) {
                                                            ShowToastDialog.showToast(
                                                                "Please select pickup location"
                                                                    .tr);
                                                          } else if (controller
                                                              .dropLocationController
                                                              .value
                                                              .text
                                                              .isEmpty) {
                                                            ShowToastDialog.showToast(
                                                                "Please select pickup location"
                                                                    .tr);
                                                          } else {
                                                            controller
                                                                .setSearchHistory();
                                                            controller
                                                                .searchRide();
                                                          }
                                                        }
                                                      },
                                                      child: Container(
                                                        width: Responsive.width(
                                                            100, context),
                                                        decoration: BoxDecoration(
                                                          color: AppThemeData
                                                              .primary300,
                                                          borderRadius:
                                                              const BorderRadius
                                                                  .only(
                                                                  bottomLeft: Radius
                                                                      .circular(
                                                                          10),
                                                                  bottomRight:
                                                                      Radius
                                                                          .circular(
                                                                              10)),
                                                          border: Border.all(
                                                            color: themeChange
                                                                    .getThem()
                                                                ? AppThemeData
                                                                    .grey700
                                                                : AppThemeData
                                                                    .grey200,
                                                          ),
                                                        ),
                                                        child: Padding(
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                                  vertical: 14),
                                                          child: Row(
                                                            mainAxisAlignment:
                                                                MainAxisAlignment
                                                                    .center,
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .center,
                                                            children: [
                                                              Text(
                                                                "Search Cab".tr,
                                                                style: TextStyle(
                                                                    fontSize: 16,
                                                                    color: themeChange.getThem()
                                                                        ? AppThemeData
                                                                            .grey50
                                                                        : AppThemeData
                                                                            .grey50,
                                                                    fontFamily:
                                                                        AppThemeData
                                                                            .medium),
                                                              ),
                                                              const SizedBox(
                                                                width: 10,
                                                              ),
                                                              const Icon(
                                                                Icons.search,
                                                                color:
                                                                    AppThemeData
                                                                        .grey50,
                                                              )
                                                            ],
                                                          ),
                                                        ),
                                                      ),
                                                    )
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        )),
          
                                    // --- NEW INTEGRATED UI FOR "OFFER POOL" ---
                                    Obx(() => Visibility(
                                        visible:
                                            controller.selectedPoolMode.value ==
                                                PoolMode.offer,
                                        child: const _OfferPoolSection())),
          
                                    // --- Recent Searches (only for Find Pool mode) ---
                                    Obx(() => Visibility(
                                          visible: controller
                                                      .selectedPoolMode.value ==
                                                  PoolMode.find &&
                                              controller.recentSearch.isNotEmpty,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        vertical: 10),
                                                child: Divider(
                                                  thickness: 5,
                                                  color: themeChange.getThem()
                                                      ? AppThemeData.grey700
                                                      : AppThemeData.grey200,
                                                ),
                                              ),
                                              Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 16),
                                                child: Row(
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        "Recent Searches".tr,
                                                        textAlign:
                                                            TextAlign.start,
                                                        style: TextStyle(
                                                          color: themeChange
                                                                  .getThem()
                                                              ? AppThemeData
                                                                  .grey100
                                                              : AppThemeData
                                                                  .grey800,
                                                          fontSize: 18,
                                                          fontFamily:
                                                              AppThemeData.medium,
                                                        ),
                                                      ),
                                                    ),
                                                    InkWell(
                                                      onTap: () {
                                                        Get.to(const ViewAllSearchScreen())
                                                            ?.then((model) {
                                                          if (model != null) {
                                                            controller
                                                                .setSearchDatatoFields(
                                                              recentSearchModel:
                                                                  model[
                                                                      'recentSearchModel'],
                                                              date: model['date'],
                                                            );
                                                          }
                                                        });
                                                      },
                                                      child: Text(
                                                        "View all".tr,
                                                        textAlign:
                                                            TextAlign.center,
                                                        style: TextStyle(
                                                          color: themeChange
                                                                  .getThem()
                                                              ? AppThemeData
                                                                  .grey200
                                                              : AppThemeData
                                                                  .grey700,
                                                          fontSize: 14,
                                                          fontFamily:
                                                              AppThemeData.medium,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              ListView.separated(
                                                separatorBuilder: (context,
                                                        index) =>
                                                    const Padding(
                                                        padding: EdgeInsets.only(
                                                            bottom: 10)),
                                                padding: const EdgeInsets.only(
                                                    top: 16),
                                                shrinkWrap: true,
                                                itemCount: controller
                                                            .recentSearch.length >
                                                        10
                                                    ? 10
                                                    : controller
                                                        .recentSearch.length,
                                                physics:
                                                    const NeverScrollableScrollPhysics(),
                                                itemBuilder: (context, index) {
                                                  RecentSearchModel
                                                      recentSearchModel =
                                                      controller
                                                          .recentSearch[index];
                                                  return Padding(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 16),
                                                    child: InkWell(
                                                        onTap: () {
                                                          if (recentSearchModel
                                                              .bookedDate!
                                                              .toDate()
                                                              .isBefore(DateTime
                                                                      .now()
                                                                  .subtract(
                                                                      const Duration(
                                                                          days:
                                                                              1)))) {
                                                            Get.to(const DatepickerScreen(),
                                                                    transition:
                                                                        Transition
                                                                            .downToUp)
                                                                ?.then((date) {
                                                              if (date
                                                                  is DateTime) {
                                                                controller.setSearchDatatoFields(
                                                                    recentSearchModel:
                                                                        recentSearchModel,
                                                                    date: date);
                                                              }
                                                            });
                                                          } else {
                                                            controller.setSearchDatatoFields(
                                                                recentSearchModel:
                                                                    recentSearchModel,
                                                                date: recentSearchModel
                                                                    .bookedDate!
                                                                    .toDate());
                                                          }
                                                        },
                                                        child: recentSearchWidget(
                                                            recentSearchModel:
                                                                recentSearchModel,
                                                            themeChange:
                                                                themeChange)),
                                                  );
                                                },
                                              )
                                            ],
                                          ),
                                        ))
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
            // --- Floating action button removed as it's no longer needed for Offer Pool ---
            floatingActionButton: null,
          ),
        );
      },
    );
  }

  buildBottomSheet(BuildContext context) {
    // buildBottomSheet implementation for "Find Pool" remains the same
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      clipBehavior: Clip.antiAliasWithSaveLayer,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final themeChange = Provider.of<DarkThemeProvider>(context);

        return GetX<HomeController>(
          init: HomeController(),
          builder: (controller) {
            return SizedBox(
              height: Responsive.height(34, context),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 15),
                            child: Text(
                              "Select Seats".tr,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: isDark ? Colors.white : Colors.black,
                              ),
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => Get.back(),
                          child: Icon(Icons.close,
                              color: isDark ? Colors.white70 : Colors.black87),
                        ),
                      ],
                    ),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          InkWell(
                            onTap: () {
                              if (controller.numberOfSheet.value > 0) {
                                controller.numberOfSheet.value -= 1;
                              }
                            },
                            child: Icon(Icons.remove,
                                color: AppThemeData.primary300),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            "${controller.numberOfSheet.value}",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: isDark ? Colors.white : Colors.black87,
                              fontSize: 62,
                              fontFamily: AppThemeData.bold,
                            ),
                          ),
                          const SizedBox(width: 10),
                          InkWell(
                            onTap: () {
                              if (controller.numberOfSheet.value < 8) {
                                controller.numberOfSheet.value += 1;
                              }
                            },
                            child:
                                Icon(Icons.add, color: AppThemeData.primary300),
                          ),
                        ],
                      ),
                    ),
                    RoundedButtonFill(
                      title: "Confirm Seat".tr,
                      color: AppThemeData.primary300,
                      textColor: AppThemeData.grey50,
                      onPress: () {
                        controller.personController.value.text =
                            controller.numberOfSheet.value.toString();
                        Get.back();
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// Widget for the "Offer Pool" section, containing the form.
class _OfferPoolSection extends StatefulWidget {
  const _OfferPoolSection();

  @override
  State<_OfferPoolSection> createState() => _OfferPoolSectionState();
}

class _OfferPoolSectionState extends State<_OfferPoolSection> {
  // Use Get.find() to get the controller initialized in the parent
  final AddYourRideController controller = Get.find<AddYourRideController>();
  final HomeController homeController = Get.find<HomeController>();

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Obx(
        () => Column(
          children: [
            Container(
              width: Responsive.width(100, context),
              decoration: BoxDecoration(
                color: themeChange.getThem()
                    ? AppThemeData.grey900
                    : AppThemeData.grey50,
                borderRadius: const BorderRadius.all(Radius.circular(10)),
                border: Border.all(
                  color: themeChange.getThem()
                      ? AppThemeData.grey700
                      : AppThemeData.grey200,
                ),
              ),
              child: Column(
                children: [
                  InkWell(
                    onTap: () async {
                      var result =
                          await Get.to(const GoogleMapSearchPlacesApi());
                      if (result != null) {
                        PlaceDetailsModel placeDetailsModel = result;
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => PlacePicker(
                              apiKey: 'AIzaSyDqPIbaiGa0QfKFCaHTxMEixVroDmfUsq4',
                              onPlacePicked: (result) {
                                Get.back();
                                setState(() {
                                  controller
                                          .pickUpLocationController.value.text =
                                      result.formattedAddress.toString();
                                  controller.pickUpLocation.value = CityModel(
                                    name: result.formattedAddress.toString(),
                                    placeId: result.placeId.toString(),
                                    geometry: Geometry(
                                        location: Location.fromJson(result
                                            .geometry!.location
                                            .toJson())),
                                  );
                                });
                              },
                              initialPosition: LatLng(
                                  placeDetailsModel
                                      .result!.geometry!.location!.lat!,
                                  placeDetailsModel
                                      .result!.geometry!.location!.lng!),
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
                      controller: controller.pickUpLocationController.value,
                      style: TextStyle(
                        fontSize: 14,
                        color: themeChange.getThem()
                            ? AppThemeData.grey50
                            : AppThemeData.grey900,
                        fontFamily: AppThemeData.medium,
                      ),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Enter Pickup Location'.tr,
                        enabled: false,
                        prefixIcon: Padding(
                          padding: const EdgeInsets.all(12),
                          child: SvgPicture.asset("assets/icons/ic_source.svg"),
                        ),
                        hintStyle: TextStyle(
                          fontSize: 14,
                          color: themeChange.getThem()
                              ? AppThemeData.grey50
                              : AppThemeData.grey900,
                          fontFamily: AppThemeData.medium,
                        ),
                      ),
                    ),
                  ),
                  const Divider(
                    height: 1,
                  ),
                  InkWell(
                    onTap: () async {
                      var result =
                          await Get.to(const GoogleMapSearchPlacesApi());
                      if (result != null) {
                        PlaceDetailsModel placeDetailsModel = result;
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => PlacePicker(
                              apiKey: 'AIzaSyDqPIbaiGa0QfKFCaHTxMEixVroDmfUsq4',
                              onPlacePicked: (result) {
                                Get.back();
                                setState(() {
                                  controller.dropLocationController.value.text =
                                      result.formattedAddress.toString();
                                  controller.dropLocation.value = CityModel(
                                    name: result.formattedAddress.toString(),
                                    placeId: result.placeId.toString(),
                                    geometry: Geometry(
                                        location: Location.fromJson(result
                                            .geometry!.location
                                            .toJson())),
                                  );
                                });
                              },
                              initialPosition: LatLng(
                                  placeDetailsModel
                                      .result!.geometry!.location!.lat!,
                                  placeDetailsModel
                                      .result!.geometry!.location!.lng!),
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
                      controller: controller.dropLocationController.value,
                      style: TextStyle(
                        fontSize: 14,
                        color: themeChange.getThem()
                            ? AppThemeData.grey50
                            : AppThemeData.grey900,
                        fontFamily: AppThemeData.medium,
                      ),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Enter Drop-off Location'.tr,
                        enabled: false,
                        prefixIcon: Padding(
                          padding: const EdgeInsets.all(12),
                          child: SvgPicture.asset(
                              "assets/icons/ic_destination.svg"),
                        ),
                        hintStyle: TextStyle(
                          fontSize: 14,
                          color: themeChange.getThem()
                              ? AppThemeData.grey50
                              : AppThemeData.grey900,
                          fontFamily: AppThemeData.medium,
                        ),
                      ),
                    ),
                  ),
                  const Divider(
                    height: 1,
                  ),
                  InkWell(
                    onTap: () async {
                      // Only allow date/time selection if not recurring or if recurring is enabled but no days selected yet
                      if (!controller.isRecurring.value || controller.recurringDays.isEmpty) {
                        BottomPicker.dateTime(
                          onSubmit: (index) async {
                            if (controller.pickUpLocationController.value.text.isEmpty) {
                              ShowToastDialog.showToast("Please First Select Pickup Location".tr);
                            } else if (controller.dropLocationController.value.text.isEmpty) {
                              ShowToastDialog.showToast("Please First Select Drop Location".tr);
                            } else {
                              ShowToastDialog.showLoader("Please wait".tr);
                              controller.selectedDate.value = index;
                              DateFormat dateFormat = DateFormat("EEE dd MMMM , hh:mm aa");
                              String string = dateFormat.format(index);
                              controller.dateController.value.text = string;
                              Duration searchRideDuration = await controller.getDuration(
                                  startLocation: controller.pickUpLocation.value.geometry!.location!,
                                  endLocation: controller.dropLocation.value.geometry!.location!);
                              var listOfRide = await controller.checkPublishRideBetweenIntervalTime();
                              controller.newPublishRideActive.value = listOfRide.where((ride) {
                                DateTime intervalDepartureTime = controller.selectedDate.value.add(Duration(
                                    hours: int.parse(Constant.intervalHoursForPublishNewRide)));
                                DateTime intervalDurationTime = intervalDepartureTime.add(searchRideDuration);
                                DateTime selectedDate = controller.selectedDate.value;
                                log("listOfRide :: Selected Date: ${Constant.dateToString(selectedDate)} selectedDate :: Interval Duration Time: ${Constant.dateToString(intervalDurationTime)}");
                                DateTime rideDepartureTime = ride.departureDateTime!.toDate();
                                return rideDepartureTime.isAfter(selectedDate) &&
                                    rideDepartureTime.isBefore(intervalDurationTime);
                              }).toList();
                              if (controller.newPublishRideActive.isEmpty) {
                                controller.OldPublishRideActive.value = listOfRide.where((ride) {
                                  DateTime pickUpTime = ride.departureDateTime!.toDate();
                                  DateTime intervalDepartureTime = pickUpTime.add(Duration(
                                      hours: int.parse(Constant.intervalHoursForPublishNewRide)));
                                  DateTime droffTime = intervalDepartureTime.add(Constant().stringConvertIntoDuration(
                                      ride.estimatedTime ?? ''));
                                  log("listOfRide :: Start Date: ${Constant.dateToString(pickUpTime)} selectedDate :: End Time: ${Constant.dateToString(droffTime)} :: Selected Date :: ${Constant.dateToString(controller.selectedDate.value)}");
                                  return controller.selectedDate.value.isAfter(pickUpTime) &&
                                      controller.selectedDate.value.isBefore(droffTime);
                                }).toList();
                              }
                              setState(() {});
                              ShowToastDialog.closeLoader();
                            }
                          },
                          minDateTime: DateTime.now(),
                          buttonAlignment: MainAxisAlignment.center,
                          displaySubmitButton: true,
                          pickerTitle: const Text(''),
                          buttonSingleColor: AppThemeData.primary300,
                        ).show(context);
                      }
                    },
                    child: TextFormField(
                      controller: controller.dateController.value,
                      style: TextStyle(
                        fontSize: 14,
                        color: themeChange.getThem()
                            ? AppThemeData.grey50
                            : AppThemeData.grey900,
                        fontFamily: AppThemeData.medium,
                      ),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Select Date & Time'.tr,
                        enabled: false, // Always false for this field
                        prefixIcon: Padding(
                          padding: const EdgeInsets.all(12),
                          child: SvgPicture.asset("assets/icons/ic_calender.svg"),
                        ),
                        hintStyle: TextStyle(
                          fontSize: 14,
                          color: themeChange.getThem()
                              ? AppThemeData.grey50
                              : AppThemeData.grey900,
                          fontFamily: AppThemeData.medium,
                        ),
                      ),
                    ),
                  ),

                  const Divider(
                    height: 1,
                  ),
                  InkWell(
                    onTap: () {
                      if (controller.newPublishRideActive.isEmpty &&
                          controller.OldPublishRideActive.isEmpty) {
                        addVehicleBuildBottomSheet(context);
                      }
                    },
                    child: TextFormField(
                      controller: controller.selectedVehicleController.value,
                      style: TextStyle(
                        fontSize: 14,
                        color: themeChange.getThem()
                            ? AppThemeData.grey50
                            : AppThemeData.grey900,
                        fontFamily: AppThemeData.medium,
                      ),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Select Vehicle'.tr,
                        enabled: false,
                        prefixIcon: Padding(
                          padding: const EdgeInsets.all(12),
                          child: SvgPicture.asset(
                            "assets/icons/ic_car.svg",
                            color: themeChange.getThem()
                                ? AppThemeData.grey700
                                : AppThemeData.grey700,
                          ),
                        ),
                        suffixIcon: const Icon(Icons.arrow_drop_down),
                        hintStyle: TextStyle(
                          fontSize: 14,
                          color: themeChange.getThem()
                              ? AppThemeData.grey50
                              : AppThemeData.grey900,
                          fontFamily: AppThemeData.medium,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(
                    height: 5,
                  ),
                   const Divider(
                    height: 1,
                  ),
                  // Recurring Ride Selector
                  Obx(() => RecurringRideSelector(
                    isRecurring: controller.isRecurring.value,
                    // Pass the initially selected date if available for pre-population
                    initialDateTime: controller.selectedDate.value,
                    recurringDays: controller.isRecurring.value ? controller.recurringDays as Map<String, String> : <String, String>{},
                    frequency: controller.recurringFrequency.value,
                    onSelection: (isRecurring, days, startDate, endDate, freq) {
                      controller.isRecurring.value = isRecurring;
                      controller.recurringDays.value = days;
                      controller.recurringFrequency.value = freq ?? 1;

                      // When recurring is turned ON or recurring days change,
                      // update the dateController to reflect the next upcoming recurring date.
                      if (isRecurring && days.isNotEmpty) {
                        _updateDateControllerForRecurring(days);
                      } else if (!isRecurring && controller.dateController.value.text.isEmpty) {
                        // If recurring is OFF and date is empty, set current date/time as fallback.
                        controller.selectedDate.value = DateTime.now();
                        controller.dateController.value.text = DateFormat('EEE dd MMMM , hh:mm aa').format(DateTime.now());
                      } else if (isRecurring && days.isEmpty) {
                         // If recurring is ON but no days selected, clear date
                        controller.dateController.value.clear();
                      }
                    },
                  )),
                  if (controller.OldPublishRideActive.isNotEmpty ||
                      controller.newPublishRideActive.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Text(
                        "You cannot create a new ride at the selected time of the periods because a previous ride is active at that time."
                            .tr,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: AppThemeData.warning400,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            RoundedButtonFill(
              title: "Next".tr,
              color: AppThemeData.primary300,
              textColor: AppThemeData.grey50,
              onPress: () async {
                if (controller.pickUpLocationController.value.text.isEmpty) {
                  ShowToastDialog.showToast("Please select pickup location".tr);
                } else if (controller.dropLocationController.value.text.isEmpty) {
                  ShowToastDialog.showToast("Please select drop location".tr);
                } else if (!controller.isRecurring.value && controller.dateController.value.text.isEmpty) {
                  // For single ride, date is mandatory
                  ShowToastDialog.showToast("Please select departure date".tr);
                } else if (controller.isRecurring.value && controller.recurringDays.isEmpty) {
                  // For recurring ride, at least one day is mandatory
                  ShowToastDialog.showToast("Please select at least one recurring day".tr);
                } else if (controller.selectedVehicleController.value.text.isEmpty) {
                  ShowToastDialog.showToast("Please select vehicle".tr);
                } else {
                  if (controller.OldPublishRideActive.isEmpty && controller.newPublishRideActive.isEmpty) {
                    if (Constant.verifyPublish == true && homeController.userModel.value.isVerify == false) {
                      showDialog(
                        context: context,
                        builder: (BuildContext context) {
                          return CustomDialogBox(
                            title: "Verification Required".tr,
                            descriptions: "You need to verify your account to continue. Please complete the verification process to access all features.".tr,
                            positiveString: "Verify".tr,
                            negativeString: "Cancel".tr,
                            positiveClick: () async {
                              Get.to(VerificationScreen());
                            },
                            negativeClick: () {
                              Get.back();
                            },
                            img: Image.asset(
                              'assets/images/ic_verify_image.png',
                              height: 40,
                              width: 40,
                            ),
                          );
                        },
                      );
                    } else {
                      // Navigate to StepOneRoutesScreen.
                      // AddYourRideController.selectedDate.value should already be set correctly
                      // by the date picker or the recurring ride selector's onSelection callback.
                    print('printing slected date adn time as ${controller.selectedDate.value}');
                      Get.to(const StepOneRoutesScreen());
                    }
                  }
                }
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // Helper to convert day name to DateTime.weekday index (1=Monday...7=Sunday)
  int _getWeekdayIndex(String dayName) {
    switch (dayName) {
      case 'Monday': return DateTime.monday;
      case 'Tuesday': return DateTime.tuesday;
      case 'Wednesday': return DateTime.wednesday;
      case 'Thursday': return DateTime.thursday;
      case 'Friday': return DateTime.friday;
      case 'Saturday': return DateTime.saturday;
      case 'Sunday': return DateTime.sunday;
      default: return -1; // Should not happen
    }
  }

  // New helper function to update dateController for recurring rides
void _updateDateControllerForRecurring(Map<String, String> selectedDays) {
  if (selectedDays.isEmpty) {
    controller.dateController.value.text = ''; // Clear if no days selected
    return;
  }

  DateTime now = DateTime.now();
  DateTime? nextUpcomingDate;

  // Find the next upcoming recurring ride date/time
  for (String dayName in selectedDays.keys.toList()) {
    String? timeString = selectedDays[dayName];
    if (timeString != null && timeString.isNotEmpty) {
      RegExp regExp = RegExp(r'TimeOfDay\((\d{2}):(\d{2})\)');
      Match? match = regExp.firstMatch(timeString);
      if (match != null) {
        int hour = int.parse(match.group(1)!);
        int minute = int.parse(match.group(2)!);
        TimeOfDay selectedTime = TimeOfDay(hour: hour, minute: minute);

        int targetWeekday = _getWeekdayIndex(dayName);
        int currentWeekday = now.weekday;

        // Calculate the number of days to add to reach the next occurrence of the target weekday
        int daysToAdd = (targetWeekday - currentWeekday + 7) % 7;

        // If daysToAdd is 0, it means the target day is today.
        // We only add 7 days if today's scheduled time has already passed.
        if (daysToAdd == 0) {
            DateTime todayDepartureTime = DateTime(
                now.year,
                now.month,
                now.day,
                selectedTime.hour,
                selectedTime.minute,
            );
            if (todayDepartureTime.isBefore(now)) {
                daysToAdd = 7;
            }
        }
        
        DateTime departureDateTime = now.add(Duration(days: daysToAdd));
        
        // Now set the time on the calculated date
        departureDateTime = DateTime(
            departureDateTime.year,
            departureDateTime.month,
            departureDateTime.day,
            selectedTime.hour,
            selectedTime.minute,
        );

        // Keep track of the earliest upcoming date among all selected recurring days
        if (nextUpcomingDate == null || departureDateTime.isBefore(nextUpcomingDate)) {
          nextUpcomingDate = departureDateTime;
        }
      }
    }
  }
  

  if (nextUpcomingDate != null) {
    controller.selectedDate.value = nextUpcomingDate;
    controller.dateController.value.text =
        DateFormat('EEE dd MMMM , hh:mm aa').format(nextUpcomingDate);
  } else {
    controller.dateController.value.text = ''; // Clear if no valid date found
  }
}


  addVehicleBuildBottomSheet(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context, listen: false);
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      // Set the background color to respect the app's theme
      backgroundColor:
          themeChange.getThem() ? AppThemeData.grey800 : AppThemeData.grey100,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(30),
        ),
      ),
      clipBehavior: Clip.antiAliasWithSaveLayer,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.50,
        minChildSize: 0.50,
        maxChildSize: 0.92,
        expand: false,
        builder: (context, scrollController) {
          return GetX<AddYourRideController>(builder: (controller) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 15),
                          child: Text(
                            "Select a vehicle".tr,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                              fontFamily: AppThemeData.bold,
                              // Apply theme-aware text color
                              color: themeChange.getThem()
                                  ? AppThemeData.grey100
                                  : AppThemeData.grey800,
                            ),
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () {
                          Get.back();
                        },
                        child: Icon(
                          Icons.close,
                          // Apply theme-aware icon color
                          color: themeChange.getThem()
                              ? AppThemeData.grey300
                              : AppThemeData.grey600,
                        ),
                      )
                    ],
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  ListView.builder(
                    controller: scrollController,
                    itemCount: controller.userVehicleList.length,
                    shrinkWrap: true,
                    physics: const BouncingScrollPhysics(),
                    itemBuilder: (context, index) {
                      VehicleInformationModel vehicleInformationModel =
                          controller.userVehicleList[index];
                      return Obx(
                        () => InkWell(
                          onTap: () {
                            controller.selectedUserVehicle.value =
                                vehicleInformationModel;
                          },
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      "${vehicleInformationModel.vehicleBrand!.name} ${vehicleInformationModel.vehicleModel!.name} (${vehicleInformationModel.licensePlatNumber})"
                                          .tr,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                          fontSize: 16,
                                          color: themeChange.getThem()
                                              ? AppThemeData.grey100
                                              : AppThemeData.grey800,
                                          fontFamily: AppThemeData.medium),
                                    ),
                                  ),
                                  Radio(
                                    value: vehicleInformationModel,
                                    groupValue:
                                        controller.selectedUserVehicle.value,
                                    activeColor: AppThemeData.primary300,
                                    onChanged: (value) {
                                      controller.selectedUserVehicle.value =
                                          value!;
                                    },
                                  ),
                                ],
                              ),
                              // Apply theme-aware divider color
                              Divider(
                                color: themeChange.getThem()
                                    ? AppThemeData.grey700
                                    : AppThemeData.grey200,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  InkWell(
                    onTap: () {
                      Get.to(const AddVehicleScreen())!.then((value) {
                        controller.getVehicleInformation();
                      });
                    },
                    child: Row(
                      children: [
                        Icon(
                          Icons.add,
                          color: AppThemeData.primary300,
                        ),
                        const SizedBox(
                          width: 10,
                        ),
                        Text(
                          "Add new vehicle".tr,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            color: AppThemeData.primary300,
                          ),
                        )
                      ],
                    ),
                  ),
                  const SizedBox(
                    height: 30,
                  ),
                  RoundedButtonFill(
                    title: "Select".tr,
                    color: AppThemeData.primary300,
                    textColor: AppThemeData.grey50,
                    onPress: () {
                      if (controller.selectedUserVehicle.value.vehicleBrand!
                          .name!.isNotEmpty) {
                        controller.selectedVehicleController.value.text =
                            "${controller.selectedUserVehicle.value.vehicleBrand!.name} ${controller.selectedUserVehicle.value.vehicleModel!.name} (${controller.selectedUserVehicle.value.licensePlatNumber})";
                        Get.back();
                      } else {
                        ShowToastDialog.showToast("Please select a vehicle".tr);
                      }
                    },
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                ],
              ),
            );
          });
        },
      ),
    );
  }
}

Widget recentSearchWidget({
  required RecentSearchModel recentSearchModel,
  required DarkThemeProvider themeChange,
  Function()? onAddToPreferred,
}) {
  HomeController controller = Get.put(HomeController());
  return Container(
    padding: const EdgeInsets.all(16),
    decoration: ShapeDecoration(
      shape: RoundedRectangleBorder(
        side: BorderSide(
            width: 1,
            color: themeChange.getThem()
                ? AppThemeData.grey700
                : AppThemeData.grey200),
        borderRadius: BorderRadius.circular(8),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                recentSearchModel.pickUpAddress ?? '',
                maxLines: 1,
                style: TextStyle(
                  color: themeChange.getThem()
                      ? AppThemeData.grey100
                      : AppThemeData.grey800,
                  fontSize: 16,
                  overflow: TextOverflow.ellipsis,
                  fontFamily: AppThemeData.medium,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: SvgPicture.asset("assets/icons/ic_right_arrow.svg"),
            ),
            Expanded(
              child: Text(
                recentSearchModel.dropAddress ?? '',
                maxLines: 1,
                style: TextStyle(
                  color: themeChange.getThem()
                      ? AppThemeData.grey100
                      : AppThemeData.grey800,
                  fontSize: 16,
                  overflow: TextOverflow.ellipsis,
                  fontFamily: AppThemeData.medium,
                ),
              ),
            ),
            PopupMenuButton<String>(
              color: Colors.grey[50],
              menuPadding: const EdgeInsets.all(0),
              padding: const EdgeInsets.all(0),
              icon: Icon(
                Icons.more_vert,
                color: themeChange.getThem()
                    ? AppThemeData.grey200
                    : AppThemeData.grey700,
              ),
              onSelected: (value) {
                if (value == 'add_to_pref') {
                  controller.addToPreferredRoute(recentSearchModel);
                }
              },
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                PopupMenuItem<String>(
                  value: 'add_to_pref',
                  child: Text(
                    'Add to preferred routes',
                    style: TextStyle(
                      color: themeChange.getThem()
                          ? AppThemeData.grey200
                          : AppThemeData.grey700,
                      fontSize: 15,
                      fontFamily: AppThemeData.regular,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 5),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(children: [
              SvgPicture.asset(
                "assets/icons/ic_user_icon.svg",
                width: 20,
                height: 20,
                colorFilter: ColorFilter.mode(
                  themeChange.getThem()
                      ? AppThemeData.grey200
                      : AppThemeData.grey700,
                  BlendMode.srcIn,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                recentSearchModel.person?.padLeft(2, '0') ?? '00',
                style: TextStyle(
                  color: themeChange.getThem()
                      ? AppThemeData.grey200
                      : AppThemeData.grey700,
                  fontSize: 12,
                  fontFamily: AppThemeData.regular,
                ),
              ),
            ]),
            Visibility(
              visible: recentSearchModel.bookedDate!
                  .toDate()
                  .isAfter(DateTime.now().subtract(const Duration(days: 1))),
              child: Text(
                Constant.dateCustomizationShow(
                    recentSearchModel.bookedDate!.toDate()),
                style: TextStyle(
                  color: themeChange.getThem()
                      ? AppThemeData.grey200
                      : AppThemeData.grey700,
                  fontSize: 12,
                  fontFamily: AppThemeData.regular,
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}