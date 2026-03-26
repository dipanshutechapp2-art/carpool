import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:poolmate/all_user_offeredModule/alluser_search.dart';
import 'package:poolmate/app/comment_section/comment_screen.dart';
import 'package:poolmate/app/dashboard_screen.dart';
import 'package:poolmate/app/home_screen/booking_details_screen.dart';
import 'package:poolmate/app/rating_view_screen/rating_view_screen.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/constant/show_toast_dialog.dart';
import 'package:poolmate/controller/dashboard_controller.dart';
import 'package:poolmate/controller/home_controller.dart';
import 'package:poolmate/model/booking_model.dart';
import 'package:poolmate/model/map/geometry.dart';
import 'package:poolmate/model/stop_over_model.dart';
import 'package:poolmate/model/user_model.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:poolmate/themes/responsive.dart';
import 'package:poolmate/themes/round_button_fill.dart';
import 'package:poolmate/utils/dark_theme_provider.dart';
import 'package:poolmate/utils/fire_store_utils.dart';
import 'package:poolmate/utils/network_image_widget.dart';
import 'package:provider/provider.dart';
import 'package:bottom_picker/bottom_picker.dart'; // Add this import
import 'package:intl/intl.dart'; // Add this import
import 'package:poolmate/app/offer_ride/widgets/recurring_ride_selector.dart'; // Import the RecurringRideSelector
import 'package:cloud_firestore/cloud_firestore.dart'; // Add this import for Timestamp

// Convert SearchScreen to StatefulWidget to manage recurring ride state
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  // State variables for recurring ride, mirrored from RecurringRideSelector
  bool _isRecurring = false;
  Map<String, String> _recurringDays = {}; // Format: {'Monday': 'TimeOfDay(09:00)'}
  DateTime? _startDate; // Not actively used, but kept for consistency
  DateTime? _endDate;   // Not actively used, but kept for consistency
  int? _frequency = 1;  // Not actively used, but kept for consistency

  // Define initial values for date/time and price for the bottom sheet
  DateTime? _selectedPostRequestDateTime;
  double? _selectedPostRequestPrice;


  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    return GetX(
        init: HomeController(),
        builder: (controller) {
          return Scaffold(
            backgroundColor: themeChange.getThem()
                ? AppThemeData.grey800
                : AppThemeData.grey100,
            appBar: AppBar(
              backgroundColor: themeChange.getThem()
                  ? AppThemeData.primary300
                  : AppThemeData.primary300,
              centerTitle: false,
              titleSpacing: 0,
              leading: IconButton(
                  onPressed: () {
                    Get.back();
                  },
                  icon: const Icon(
                    Icons.chevron_left_outlined,
                    color: Colors.white,
                  )),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          controller.pickUpLocationController.value.text,
                          maxLines: 1,
                          style: TextStyle(
                            color: themeChange.getThem()
                                ? AppThemeData.grey50
                                : AppThemeData.grey50,
                            fontSize: 16,
                            overflow: TextOverflow.ellipsis,
                            fontFamily: AppThemeData.medium,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: SvgPicture.asset(
                          "assets/icons/ic_right_arrow.svg",
                          colorFilter: const ColorFilter.mode(
                              AppThemeData.grey50, BlendMode.srcIn),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          controller.dropLocationController.value.text,
                          maxLines: 1,
                          style: TextStyle(
                            color: themeChange.getThem()
                                ? AppThemeData.grey50
                                : AppThemeData.grey50,
                            fontSize: 16,
                            overflow: TextOverflow.ellipsis,
                            fontFamily: AppThemeData.medium,
                          ),
                        ),
                      )
                    ],
                  ),
                  Text(
                    controller.dateController.value.text,
                    maxLines: 1,
                    style: TextStyle(
                      color: themeChange.getThem()
                          ? AppThemeData.grey50
                          : AppThemeData.grey50,
                      fontSize: 12,
                      overflow: TextOverflow.ellipsis,
                      fontFamily: AppThemeData.medium,
                    ),
                  )
                ],
              ),
              elevation: 0,
            ),
            body: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(
                    height: 40,
                  ),
                  if (controller.searchedBookingList.length == 0)
                    Center(
                      child: Column(
                        children: [
                          const SizedBox(height: 60),
                          Icon(
                            Icons.directions_car_outlined,
                            size: 80,
                            color: themeChange.getThem()
                                ? AppThemeData.grey500
                                : AppThemeData.grey400,
                          ),
                          const SizedBox(height: 20),
                          Text(
                            "No rides found for your route",
                            style: TextStyle(
                              color: themeChange.getThem()
                                  ? AppThemeData.grey300
                                  : AppThemeData.grey600,
                              fontSize: 18,
                              fontFamily: AppThemeData.medium,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            "Be the first to post this ride!",
                            style: TextStyle(
                              color: themeChange.getThem()
                                  ? AppThemeData.grey400
                                  : AppThemeData.grey500,
                              fontSize: 14,
                              fontFamily: AppThemeData.regular,
                            ),
                          ),
                          const SizedBox(height: 30),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppThemeData.primary300,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 24, vertical: 12),
                              elevation: 2,
                            ),
                            onPressed: () async {
                              // Show the new consolidated bottom sheet
                              await _showPostRideRequestBottomSheet(context, controller);
                            },
                            icon: const Icon(
                              Icons.add,
                              color: AppThemeData.grey50,
                            ),
                            label: const Text(
                              'Post Ride Request',
                              style: TextStyle(
                                color: AppThemeData.grey50,
                                fontSize: 16,
                                fontFamily: AppThemeData.medium,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Expanded(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: controller.searchedBookingList.length,
                      itemBuilder: (context, index) {
                        BookingModel bookingModel =
                            controller.searchedBookingList[index];

                        return FutureBuilder<StopOverModel?>(
                            future: controller.getPrice(bookingModel),
                            builder: (context, snapshot) {
                              switch (snapshot.connectionState) {
                                case ConnectionState.waiting:
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 60),
                                    child: Constant.loader(),
                                  );
                                case ConnectionState.done:
                                  if (snapshot.hasError) {
                                    return GestureDetector(
                                        onTap: () {
                                          print(snapshot.error.toString());
                                          print(
                                              'snapshto is ${snapshot.data}');
                                        },
                                        child: Text(snapshot.error.toString()));
                                  } else if (snapshot.data == null) {
                                    return SizedBox();
                                  } else {
                                    StopOverModel stopOverModel =
                                        snapshot.data!;
                                    return InkWell(
                                      onTap: () {
                                        print(stopOverModel.toJson());
                                        print(
                                            'printing the pcikup location  form controller as ${controller.pickUpLocation.value.toJson()}');
                                        print(
                                            'printing the drop location form controller as ${controller.dropLocation.value.toJson()}');
                                        Get.to(const BookingDetailsScreen(),
                                            arguments: {
                                              "bookingModel": bookingModel,
                                              "stopOverModel": stopOverModel
                                            });
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 5),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: themeChange.getThem()
                                                ? AppThemeData.grey900
                                                : AppThemeData.grey50,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.all(20),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Expanded(
                                                      child: RichText(
                                                        text: TextSpan(
                                                          style:
                                                              Theme.of(context)
                                                                  .textTheme
                                                                  .bodyLarge,
                                                          children: [
                                                            WidgetSpan(
                                                                child: Constant.getCityName(
                                                                    themeChange,
                                                                    Location(
                                                                        lat: stopOverModel
                                                                            .startLocation!
                                                                            .lat,
                                                                        lng: stopOverModel
                                                                            .startLocation!
                                                                            .lng))),
                                                            WidgetSpan(
                                                              child: Padding(
                                                                padding: const EdgeInsets
                                                                    .symmetric(
                                                                    horizontal:
                                                                        10),
                                                                child: SvgPicture
                                                                    .asset(
                                                                        "assets/icons/ic_right_arrow.svg"),
                                                              ),
                                                            ),
                                                            WidgetSpan(
                                                                child: Constant.getCityName(
                                                                    themeChange,
                                                                    Location(
                                                                        lat: stopOverModel
                                                                            .endLocation!
                                                                            .lat,
                                                                        lng: stopOverModel
                                                                            .endLocation!
                                                                            .lng)))
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                    Text(
                                                      Constant.amountShow(
                                                          amount: stopOverModel
                                                              .price),
                                                      maxLines: 1,
                                                      style: TextStyle(
                                                        color: themeChange
                                                                .getThem()
                                                            ? AppThemeData
                                                                .grey100
                                                            : AppThemeData
                                                                .grey800,
                                                        fontSize: 16,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        fontFamily:
                                                            AppThemeData.bold,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(
                                                  height: 5,
                                                ),
                                                Text(
                                                  Constant.timestampToDateTime(
                                                      bookingModel
                                                          .departureDateTime!),
                                                  maxLines: 1,
                                                  style: TextStyle(
                                                    color: themeChange.getThem()
                                                        ? AppThemeData.grey200
                                                        : AppThemeData.grey700,
                                                    fontSize: 12,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    fontFamily:
                                                        AppThemeData.regular,
                                                  ),
                                                ),
                                                const SizedBox(
                                                  height: 10,
                                                ),
                                                Row(
                                                  children: [
                                                    SvgPicture.asset(
                                                      "assets/icons/ic_walk.svg",
                                                      colorFilter:
                                                          const ColorFilter
                                                              .mode(
                                                              AppThemeData
                                                                  .secondary300,
                                                              BlendMode.srcIn),
                                                    ),
                                                    Text(
                                                      "${Constant.calculateDistance(Location(lat: stopOverModel.startLocation!.lat, lng: stopOverModel.startLocation!.lng), controller.pickUpLocation.value).toStringAsFixed(2)} ${Constant.distanceType}",
                                                      maxLines: 1,
                                                      style: TextStyle(
                                                        color: themeChange
                                                                .getThem()
                                                            ? AppThemeData
                                                                .grey200
                                                            : AppThemeData
                                                                .grey700,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        fontFamily: AppThemeData
                                                            .regular,
                                                      ),
                                                    ),
                                                    const Icon(
                                                      Icons
                                                          .chevron_right_outlined,
                                                      color:
                                                          AppThemeData.grey700,
                                                    ),
                                                    SvgPicture.asset(
                                                      "assets/icons/ic_car.svg",
                                                      colorFilter:
                                                          ColorFilter.mode(
                                                              themeChange
                                                                      .getThem()
                                                                  ? AppThemeData
                                                                      .grey300
                                                                  : AppThemeData
                                                                      .grey600,
                                                              BlendMode.srcIn),
                                                    ),
                                                    const Icon(
                                                      Icons
                                                          .chevron_right_outlined,
                                                      color:
                                                          AppThemeData.grey700,
                                                    ),
                                                    SvgPicture.asset(
                                                      "assets/icons/ic_walk.svg",
                                                      colorFilter:
                                                          const ColorFilter
                                                              .mode(
                                                              AppThemeData
                                                                  .success400,
                                                              BlendMode.srcIn),
                                                    ),
                                                    Text(
                                                      "${Constant.calculateDistance(Location(lat: stopOverModel.endLocation!.lat, lng: stopOverModel.endLocation!.lng), controller.dropLocation.value).toStringAsFixed(2)} ${Constant.distanceType}",
                                                      maxLines: 1,
                                                      style: TextStyle(
                                                        color: themeChange
                                                                .getThem()
                                                            ? AppThemeData
                                                                .grey200
                                                            : AppThemeData
                                                                .grey700,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        fontFamily: AppThemeData
                                                            .regular,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const Padding(
                                                  padding: EdgeInsets.symmetric(
                                                      vertical: 10),
                                                  child: Divider(),
                                                ),
                                                FutureBuilder<UserModel?>(
                                                    future: FireStoreUtils
                                                        .getUserProfile(
                                                            bookingModel
                                                                .createdBy
                                                                .toString()),
                                                    builder:
                                                        (context, snapshot) {
                                                      switch (snapshot
                                                          .connectionState) {
                                                        case ConnectionState
                                                              .waiting:
                                                          return Constant
                                                              .loader();
                                                        case ConnectionState
                                                              .done:
                                                          if (snapshot
                                                              .hasError) {
                                                            return Text(snapshot
                                                                .error
                                                                .toString());
                                                          } else {
                                                            UserModel?
                                                                userModel =
                                                                snapshot.data;
                                                            return userModel
                                                                        ?.id ==
                                                                    null
                                                                ? Padding(
                                                                    padding: const EdgeInsets
                                                                        .symmetric(
                                                                        vertical:
                                                                            4),
                                                                    child:
                                                                        Center(
                                                                      child:
                                                                          Text(
                                                                        'Driver is not available'
                                                                            .tr,
                                                                        style:
                                                                            TextStyle(
                                                                          color: themeChange.getThem()
                                                                              ? AppThemeData.grey100
                                                                              : AppThemeData.grey800,
                                                                          fontFamily:
                                                                              AppThemeData.medium,
                                                                          fontSize:
                                                                              16,
                                                                        ),
                                                                      ),
                                                                    ),
                                                                  )
                                                                : Row(
                                                                    children: [
                                                                      Stack(
                                                                        children: [
                                                                          ClipRRect(
                                                                            borderRadius:
                                                                                BorderRadius.circular(60),
                                                                            child:
                                                                                NetworkImageWidget(
                                                                              fit: BoxFit.cover,
                                                                              imageUrl: userModel!.profilePic.toString(),
                                                                              height: Responsive.width(10, context),
                                                                              width: Responsive.width(10, context),
                                                                            ),
                                                                          ),
                                                                          bookingModel.driverVerify == true
                                                                              ? Positioned(bottom: 0, right: 0, child: SvgPicture.asset("assets/icons/ic_verify.svg"))
                                                                              : const SizedBox()
                                                                        ],
                                                                      ),
                                                                      const SizedBox(
                                                                        width:
                                                                            10,
                                                                      ),
                                                                      Expanded(
                                                                        child:
                                                                            Column(
                                                                          crossAxisAlignment:
                                                                              CrossAxisAlignment.start,
                                                                          children: [
                                                                            Text(
                                                                              userModel.fullName().toString(),
                                                                              style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800, fontFamily: AppThemeData.medium, fontSize: 16),
                                                                            ),
                                                                            Row(
                                                                              children: [
                                                                                Text(
                                                                                  Constant.calculateReview(reviewCount: userModel.reviewCount, reviewSum: userModel.reviewSum),
                                                                                  style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700, fontFamily: AppThemeData.medium, fontSize: 14),
                                                                                ),
                                                                                const SizedBox(
                                                                                  width: 5,
                                                                                ),
                                                                                Icon(
                                                                                  Icons.star,
                                                                                  size: 14,
                                                                                  color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700,
                                                                                ),
                                                                                const SizedBox(
                                                                                  width: 5,
                                                                                ),
                                                                                Text(
                                                                                  "•",
                                                                                  style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey500 : AppThemeData.grey500, fontFamily: AppThemeData.medium, fontSize: 14),
                                                                                ),
                                                                                const SizedBox(
                                                                                  width: 5,
                                                                                ),
                                                                                InkWell(
                                                                                  onTap: () {
                                                                                    Get.to(const RatingViewScreen(), arguments: {
                                                                                      "receiverUserId": userModel.id
                                                                                    });
                                                                                  },
                                                                                  child: Text(
                                                                                    "${double.parse(userModel.reviewCount ?? "0").toStringAsFixed(0)} Ratings",
                                                                                    style: TextStyle(decoration: TextDecoration.underline, decorationColor: AppThemeData.primary300, color: themeChange.getThem() ? AppThemeData.primary300 : AppThemeData.primary300, fontFamily: AppThemeData.medium, fontSize: 14),
                                                                                  ),
                                                                                ),
                                                                              ],
                                                                            ),
                                                                          ],
                                                                        ),
                                                                      ),
                                                                      bookingModel.driverVerify ==
                                                                              true
                                                                          ? RoundedButtonFill(
                                                                              title: "Safe",
                                                                              color: AppThemeData.info400,
                                                                              textColor: AppThemeData.grey50,
                                                                              width: 14,
                                                                              height: 4,
                                                                              onPress: () {},
                                                                            )
                                                                          : const SizedBox(),
                                                                      const SizedBox(
                                                                        width:
                                                                            5,
                                                                      ),
                                                                      bookingModel.womenOnly ==
                                                                              false
                                                                          ? const SizedBox()
                                                                          : SvgPicture
                                                                              .asset(
                                                                              "assets/icons/ic_woman_icon.svg",
                                                                              colorFilter: ColorFilter.mode(themeChange.getThem() ? Colors.pink : Colors.pink, BlendMode.srcIn),
                                                                            ),
                                                                      const SizedBox(
                                                                        width:
                                                                            10,
                                                                      ),
                                                                      SvgPicture
                                                                          .asset(
                                                                        "assets/icons/ic_luggage.svg",
                                                                        colorFilter: ColorFilter.mode(
                                                                            themeChange.getThem()
                                                                                ? AppThemeData.grey300
                                                                                : AppThemeData.grey600,
                                                                            BlendMode.srcIn),
                                                                      )
                                                                    ],
                                                                  );
                                                          }
                                                        default:
                                                          return Text(
                                                              'Error'.tr);
                                                      }
                                                    })
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }
                                default:
                                  return SizedBox();
                              }
                            });
                      },
                    ),
                  )
                ],
              ),
            ),
            floatingActionButtonLocation:
                FloatingActionButtonLocation.centerFloat,
            floatingActionButton: controller.searchedBookingList.length > 0
                ? FloatingActionButton.extended(
                    isExtended: true,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(40)),
                    backgroundColor: AppThemeData.primary300,
                    onPressed: () async {
                      filterBuildBottomSheet(themeChange, context);
                    },
                    icon: const Icon(Icons.filter_alt_sharp,
                        color: AppThemeData.grey50),
                    label: const Text(
                      'Filters',
                      style: TextStyle(color: AppThemeData.grey50),
                    ),
                  )
                : null,
          );
        });
  }

  // New bottom sheet for Post Ride Request, integrating date/time, recurring, and price
  Future<void> _showPostRideRequestBottomSheet(BuildContext context, HomeController controller) async {
    final themeChange = Provider.of<DarkThemeProvider>(context, listen: false);

    // Reset recurring state for the bottom sheet
    _isRecurring = false;
    _recurringDays = {};
    _selectedPostRequestDateTime = null; // Clear previously selected single date/time

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 10,
                    offset: Offset(0, -5),
                  ),
                ],
              ),
              child: DraggableScrollableSheet(
                initialChildSize: 0.7, // Adjust initial height
                minChildSize: 0.5,
                maxChildSize: 0.9,
                expand: false,
                builder: (context, scrollController) {
                  return Column(
                    children: [
                      // Handle bar
                      Container(
                        margin: const EdgeInsets.symmetric(vertical: 12),
                        height: 5,
                        width: 50,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2.5),
                        ),
                      ),
                      // Title
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Post Ride Request',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.close, color: Colors.grey[600]),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ],
                        ),
                      ),
                      Divider(height: 1, color: Colors.grey[200]),
                      Expanded(
                        child: SingleChildScrollView(
                          controller: scrollController,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Date & Time Selection (for single ride)
                              if (!_isRecurring) // Only show if not recurring
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Select Date & Time:',
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    InkWell(
                                      onTap: () async {
                                        BottomPicker.dateTime(
                                          onSubmit: (index) {
                                            setModalState(() {
                                              _selectedPostRequestDateTime = index;
                                            });
                                          },
                                          minDateTime: DateTime.now(),
                                          buttonAlignment: MainAxisAlignment.center,
                                          displaySubmitButton: true,
                                          pickerTitle: const Text(''),
                                          buttonSingleColor: AppThemeData.primary300,
                                        ).show(context);
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                        decoration: BoxDecoration(
                                          border: Border.all(color: Colors.grey.shade300),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(Icons.calendar_today, color: AppThemeData.primary300),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Text(
                                                _selectedPostRequestDateTime != null
                                                    ? DateFormat('EEE dd MMMM , hh:mm aa').format(_selectedPostRequestDateTime!)
                                                    : 'Tap to select date & time'.tr,
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  color: _selectedPostRequestDateTime != null ? Colors.black87 : Colors.grey.shade600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                  ],
                                ),
                              // Recurring Ride Selector
                              RecurringRideSelector(
                                isRecurring: _isRecurring,
                                recurringDays: _recurringDays,
                                startDate: _startDate,
                                endDate: _endDate,
                                frequency: _frequency,
                                initialDateTime: _selectedPostRequestDateTime, // Pass initial single time
                                onSelection: (isRecurring, days, startDate, endDate, freq) {
                                  setModalState(() {
                                    _isRecurring = isRecurring;
                                    _recurringDays = days;
                                    _startDate = startDate;
                                    _endDate = endDate;
                                    _frequency = freq;
                                    // If recurring is enabled, clear single date/time
                                    if (isRecurring) {
                                      _selectedPostRequestDateTime = null;
                                    } else {
                                       // If recurring is disabled, ensure at least a default single date/time is set
                                      _selectedPostRequestDateTime = _selectedPostRequestDateTime ?? DateTime.now();
                                    }
                                  });
                                },
                              ),
                              const SizedBox(height: 20),

                              // Price Selection (same as existing _showPriceSelectionDialog logic)
                              Text(
                                'Set Your Price:',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 10),
                              _buildPricePicker(setModalState, themeChange),
                              const SizedBox(height: 30),
                            ],
                          ),
                        ),
                      ),
                      // Action buttons
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppThemeData.primary300,
                                  side: BorderSide(color: AppThemeData.primary300),
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: const Text(
                                  'Cancel',
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () async {
                                  if (!_isRecurring && _selectedPostRequestDateTime == null) {
                                    ShowToastDialog.showToast('Please select a date and time for your ride.');
                                    return;
                                  }
                                  if (_isRecurring && _recurringDays.isEmpty) {
                                    ShowToastDialog.showToast('Please select at least one day for your recurring ride.');
                                    return;
                                  }
                                  if (_selectedPostRequestPrice == null || _selectedPostRequestPrice! <= 0) {
                                    ShowToastDialog.showToast('Please set a valid price for your ride.');
                                    return;
                                  }

                                  // Handle posting based on recurring or single ride
                                  if (_isRecurring) {
                                    await _postRecurringRideRequest(controller, _recurringDays, _selectedPostRequestPrice!);
                                  } else {
                                    await _postSingleRideRequest(controller, _selectedPostRequestDateTime!, _selectedPostRequestPrice!);
                                  }

                                  Navigator.pop(context); // Close bottom sheet
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppThemeData.primary300,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  elevation: 3,
                                ),
                                child: const Text(
                                  'Post Ride',
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  // Extracted price picker widget
  Widget _buildPricePicker(StateSetter setModalState, DarkThemeProvider themeChange) {
    // Controller for manual price input
    final TextEditingController priceInputController = TextEditingController(text: _selectedPostRequestPrice?.toStringAsFixed(0) ?? '0');
    bool isEditingPrice = false;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            InkWell(
              onTap: () {
                setModalState(() {
                  _selectedPostRequestPrice = (_selectedPostRequestPrice ?? 0) - 5;
                  if (_selectedPostRequestPrice! < 0) _selectedPostRequestPrice = 0;
                  isEditingPrice = false;
                  priceInputController.text = _selectedPostRequestPrice!.toStringAsFixed(0);
                });
              },
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppThemeData.primary300),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(6.0),
                  child: Icon(Icons.remove, color: AppThemeData.primary300),
                ),
              ),
            ),
            const SizedBox(width: 20),
            GestureDetector(
              onTap: () {
                setModalState(() {
                  isEditingPrice = true;
                  priceInputController.text = _selectedPostRequestPrice?.toStringAsFixed(0) ?? '0';
                });
                Future.delayed(const Duration(milliseconds: 100), () {
                  if (priceInputController.text.isNotEmpty) {
                    priceInputController.selection = TextSelection(
                      baseOffset: 0,
                      extentOffset: priceInputController.text.length,
                    );
                  }
                });
              },
              child: Container(
                width: 120,
                child: isEditingPrice
                    ? TextField(
                        controller: priceInputController,
                        keyboardType: TextInputType.numberWithOptions(decimal: true),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
                          fontSize: 28,
                          fontFamily: AppThemeData.bold,
                        ),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                          isDense: true,
                        ),
                        onSubmitted: (value) {
                          double? newPrice = double.tryParse(value);
                          setModalState(() {
                            if (newPrice != null && newPrice >= 0) {
                              _selectedPostRequestPrice = newPrice;
                            } else {
                              _selectedPostRequestPrice = 0; // Default to 0 or handle error
                            }
                            isEditingPrice = false;
                            priceInputController.text = _selectedPostRequestPrice!.toStringAsFixed(0);
                          });
                        },
                        onTapOutside: (event) {
                          double? newPrice = double.tryParse(priceInputController.text);
                          setModalState(() {
                            if (newPrice != null && newPrice >= 0) {
                              _selectedPostRequestPrice = newPrice;
                            } else {
                              _selectedPostRequestPrice = 0; // Default to 0 or handle error
                            }
                            isEditingPrice = false;
                            priceInputController.text = _selectedPostRequestPrice!.toStringAsFixed(0);
                          });
                        },
                      )
                    : Center(
                        child: Text(
                          Constant.amountShow(amount: _selectedPostRequestPrice?.toStringAsFixed(0) ?? '0'),
                          style: TextStyle(
                            color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
                            fontSize: 28,
                            fontFamily: AppThemeData.bold,
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 20),
            InkWell(
              onTap: () {
                setModalState(() {
                  _selectedPostRequestPrice = (_selectedPostRequestPrice ?? 0) + 5;
                  isEditingPrice = false;
                  priceInputController.text = _selectedPostRequestPrice!.toStringAsFixed(0);
                });
              },
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppThemeData.primary300),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(6.0),
                  child: Icon(Icons.add, color: AppThemeData.primary300),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          isEditingPrice ? "Enter your desired price" : "You can adjust your seat price or tap to edit",
          style: TextStyle(
            color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600,
            fontSize: 14,
            fontFamily: AppThemeData.regular,
          ),
        ),
      ],
    );
  }

  // --- Functions to post ride requests ---
  Future<void> _postSingleRideRequest(HomeController controller, DateTime selectedDateTime, double selectedPrice) async {
    // Round time as before
    int minute = selectedDateTime.minute;
    int roundedMinute;
    if (minute % 5 == 0) {
      roundedMinute = minute; // No change if already multiple of 5
    } else if (minute % 5 < 3) {
      roundedMinute = (minute ~/ 5) * 5;
    } else {
      roundedMinute = ((minute ~/ 5) * 5) + 5;
    }
    int roundedHour = selectedDateTime.hour;
    if (roundedMinute >= 60) {
      roundedMinute = 0;
      roundedHour = (roundedHour + 1) % 24;
    }
    final DateTime adjustedDateTime = DateTime(selectedDateTime.year, selectedDateTime.month, selectedDateTime.day, roundedHour, roundedMinute);

    await _postRideRequest(
      controller,
      adjustedDateTime,
      selectedPrice,
      false, // isRecurring = false
      {},    // recurringDays = empty
    );
  }


// In search_screen.dart, inside _SearchScreenState class

Future<void> _postRecurringRideRequest(HomeController controller, Map<String, String> recurringDays, double selectedPrice) async {
  if (recurringDays.isEmpty) {
    ShowToastDialog.showToast('No recurring days selected. Please select at least one day.');
    return;
  }

  ShowToastDialog.showLoader("Posting Recurring Ride Requests...");

  try {
    DateTime now = DateTime.now(); // Current precise time: July 15, 2025 12:04:17 PM IST

    for (String dayName in recurringDays.keys) {
      String? timeString = recurringDays[dayName];
      if (timeString == null) {
        print('Warning: Time not found for day: $dayName');
        continue;
      }

      final regex = RegExp(r'TimeOfDay\((\d{1,2}):(\d{2})\)');
      final match = regex.firstMatch(timeString);
      if (match == null || match.groupCount != 2) {
        print('Warning: Could not parse time string: $timeString for day: $dayName');
        continue;
      }
      final int hour = int.parse(match.group(1)!);
      final int minute = int.parse(match.group(2)!);

      // Get target weekday index (1 for Monday, ..., 7 for Sunday) as per DateTime.weekday
      int targetWeekday = _getWeekdayIndex(dayName);

      // Create a DateTime object for the target time on TODAY's date
      DateTime targetTimeToday = DateTime(now.year, now.month, now.day, hour, minute);

      DateTime finalRideDate;

      // Calculate the difference in days to reach the target weekday from today's weekday
      int daysToAdd = targetWeekday - now.weekday;

      if (daysToAdd < 0) {
        // If target day has already passed this week (e.g., today is Wednesday, target is Monday),
        // schedule for next week.
        daysToAdd += 7;
      } else if (daysToAdd == 0) {
        // If target day is today, check if the time has already passed
        if (targetTimeToday.isBefore(now)) {
          // If time has passed today, schedule for the same day next week
          daysToAdd += 7;
        }
        // If time is in the future today, daysToAdd remains 0, so it will be today.
      }
      // If daysToAdd is positive (e.g., today is Tuesday, target is Wednesday),
      // it means the target day is later this week.

      finalRideDate = now.add(Duration(days: daysToAdd)); // Add days to NOW's date
      finalRideDate = DateTime(finalRideDate.year, finalRideDate.month, finalRideDate.day, hour, minute); // Set the specific time

      // Post each individual ride request with the calculated finalRideDate
      await _postRideRequest(controller, finalRideDate, selectedPrice, true, recurringDays); //
    }

    ShowToastDialog.closeLoader();
    ShowToastDialog.showToast("Recurring Ride Requests Posted Successfully!".tr); //
  WidgetsBinding.instance.addPostFrameCallback((_) {
      // Navigate to DashboardScreen
      Get.offAll(() => const DashBoardScreen()); // Navigate to DashboardScreen
      // Set the selected index to the 'Search History' tab (index 2)
      Get.find<DashboardScreenController>().selectedIndex.value = 2; //
    });
  } catch (e) {
    ShowToastDialog.closeLoader(); //
    ShowToastDialog.showToast("Failed to post recurring ride requests. Please try again.".tr); //
    print('Error posting recurring ride requests: $e'); //
  }
}

// Helper function to get weekday index from day name (consistent with DateTime.weekday)
// This function should be defined within the _SearchScreenState class
int _getWeekdayIndex(String dayName) {
  switch (dayName) {
    case 'Monday': return DateTime.monday; //
    case 'Tuesday': return DateTime.tuesday; //
    case 'Wednesday': return DateTime.wednesday; //
    case 'Thursday': return DateTime.thursday; //
    case 'Friday': return DateTime.friday; //
    case 'Saturday': return DateTime.saturday; //
    case 'Sunday': return DateTime.sunday; //
    default: return 0; // Should not happen
  }
}
 // Modified _postRideRequest to handle both single and recurring
Future<void> _postRideRequest(
    HomeController controller,
    DateTime selectedDateTime, // Non-nullable, specific date for this instance
    double selectedPrice,
    bool isRecurring,
    Map<String, String> recurringDays,
  ) async {
    try {
      String currentUserId = FireStoreCommentUtils.getCurrentUid() ?? '';

      Map<String, dynamic> rideRequestData = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'userId': currentUserId,
        'pickupLocation': {
          'address': controller.pickUpLocationController.value.text,
          'latitude': controller.pickUpLocation.value.lat,
          'longitude': controller.pickUpLocation.value.lng,
        },
        'dropLocation': {
          'address': controller.dropLocationController.value.text,
          'latitude': controller.dropLocation.value.lat,
          'longitude': controller.dropLocation.value.lng,
        },
        'isRecurring': isRecurring,
        // Set the requestedDateTime as a timestamp
        'requestedDateTime': selectedDateTime.millisecondsSinceEpoch,
        'status': 'pending',
        'createdAt': DateTime.now().millisecondsSinceEpoch,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
        'userOfferPrice': selectedPrice,
        'date': _formatDateToReadable(selectedDateTime),
        'time': TimeOfDay.fromDateTime(selectedDateTime).format(context),
        'recurringDays': recurringDays,
      };

      print("Posting Ride Request Data: $rideRequestData");

      await controller.setRideRequestPost(
        // Pass the actual timestamp here
        rideInstanceTimestamp: Timestamp.fromDate(selectedDateTime),
        userOfferprice: selectedPrice,
        date: _formatDateForFirestore(DateFormat('MMMM dd,yyyy').format(selectedDateTime)),
        isRecurring: isRecurring,
        recurringDays: recurringDays,
      );
    } catch (e) {
      print('Error posting ride request: $e');
      rethrow;
    }
  }

  String _formatDateForFirestore(String inputDate) {
    DateTime now = DateTime.now();

    if (inputDate.toLowerCase() == "today") {
      return _formatDateToReadable(now);
    } else if (inputDate.toLowerCase() == "tomorrow") {
      DateTime tomorrow = now.add(const Duration(days: 1));
      return _formatDateToReadable(tomorrow);
    } else {
      try {
        DateTime parsed = DateFormat('MMMM dd,yyyy').parse(inputDate); // Use specific format
        return _formatDateToReadable(parsed);
      } catch (e) {
        print("Error parsing inputDate: $inputDate, error: $e, defaulting to now.");
        return _formatDateToReadable(now);
      }
    }
  }

  String _formatDateToReadable(DateTime date) {
    return "${_getMonthName(date.month)} ${date.day.toString().padLeft(2, '0')}, ${date.year}";
  }

  String _getMonthName(int month) {
    const months = [
      "January", "February", "March", "April", "May", "June",
      "July", "August", "September", "October", "November", "December"
    ];
    return months[month - 1];
  }

  filterBuildBottomSheet(themeChange, BuildContext context) {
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
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.90,
        minChildSize: 0.50,
        maxChildSize: 0.90,
        expand: false,
        builder: (context, scrollController) {
          final themeChange = Provider.of<DarkThemeProvider>(context);
          return GetX(
              init: HomeController(),
              builder: (controller) {
                return Scaffold(
                    body: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 5),
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 15),
                                    child: Text(
                                      "Filters".tr,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                InkWell(
                                    onTap: () {
                                      Get.back();
                                    },
                                    child: const Icon(Icons.close))
                              ],
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 10),
                              child: Divider(),
                            ),
                            Text(
                              "Departure time".tr,
                              style: TextStyle(
                                  color: themeChange.getThem()
                                      ? AppThemeData.grey100
                                      : AppThemeData.grey800,
                                  fontFamily: AppThemeData.bold,
                                  fontSize: 16),
                            ),
                            ListView.builder(
                              shrinkWrap: true,
                              itemCount: controller.departureTime.length,
                              physics: const NeverScrollableScrollPhysics(),
                              itemBuilder: (context, index) {
                                return Obx(
                                  () => Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          controller.departureTime[index].title,
                                          style: TextStyle(
                                              color: themeChange.getThem()
                                                  ? AppThemeData.grey200
                                                  : AppThemeData.grey700,
                                              fontFamily: AppThemeData.medium,
                                              fontSize: 14),
                                        ),
                                      ),
                                      Checkbox(
                                        visualDensity: VisualDensity.compact,
                                        activeColor: AppThemeData.primary300,
                                        value: controller.selectedDepartureTime
                                            .contains(controller
                                                .departureTime[index]),
                                        onChanged: (val) {
                                          if (controller.selectedDepartureTime
                                              .contains(controller
                                                  .departureTime[index])) {
                                            controller.selectedDepartureTime
                                                .remove(controller
                                                    .departureTime[index]);
                                          } else {
                                            controller.selectedDepartureTime
                                                .add(controller
                                                    .departureTime[index]);
                                          }
                                        },
                                      )
                                    ],
                                  ),
                                );
                              },
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 10),
                              child: Divider(),
                            ),
                            Text(
                              "Driver Preferences".tr,
                              style: TextStyle(
                                  color: themeChange.getThem()
                                      ? AppThemeData.grey100
                                      : AppThemeData.grey800,
                                  fontFamily: AppThemeData.bold,
                                  fontSize: 16),
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    "Verify Drivers".tr,
                                    style: TextStyle(
                                        color: themeChange.getThem()
                                            ? AppThemeData.grey200
                                            : AppThemeData.grey700,
                                        fontFamily: AppThemeData.medium,
                                        fontSize: 14),
                                  ),
                                ),
                                Transform.scale(
                                  scale: 0.8,
                                  child: CupertinoSwitch(
                                    value: controller.verifyDriver.value,
                                    activeColor: AppThemeData.primary300,
                                    onChanged: (value) {
                                      controller.verifyDriver.value = value;
                                    },
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    "Woman only".tr,
                                    style: TextStyle(
                                        color: themeChange.getThem()
                                            ? AppThemeData.grey200
                                            : AppThemeData.grey700,
                                        fontFamily: AppThemeData.medium,
                                        fontSize: 14),
                                  ),
                                ),
                                Transform.scale(
                                  scale: 0.8,
                                  child: CupertinoSwitch(
                                    value: controller.isWoman.value,
                                    activeColor: AppThemeData.primary300,
                                    onChanged: (value) {
                                      controller.isWoman.value = value;
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 10),
                              child: Divider(),
                            ),
                            Text(
                              "Price Range".tr,
                              style: TextStyle(
                                  color: themeChange.getThem()
                                      ? AppThemeData.grey100
                                      : AppThemeData.grey800,
                                  fontFamily: AppThemeData.bold,
                                  fontSize: 16),
                            ),
                            RangeSlider(
                              values: controller.currentRangeValues.value,
                              max: 10000,
                              divisions: 5000,
                              activeColor: AppThemeData.primary300,
                              labels: RangeLabels(
                                controller.currentRangeValues.value.start
                                    .round()
                                    .toString(),
                                controller.currentRangeValues.value.end
                                    .round()
                                    .toString(),
                              ),
                              onChanged: (RangeValues values) {
                                controller.currentRangeValues.value = values;
                                controller.minPriceController.value.text =
                                    controller.currentRangeValues.value.start
                                        .round()
                                        .toString();
                                controller.maxPriceController.value.text =
                                    controller.currentRangeValues.value.end
                                        .round()
                                        .toString();
                              },
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Min Price".tr,
                                        style: TextStyle(
                                            color: themeChange.getThem()
                                                ? AppThemeData.grey100
                                                : AppThemeData.grey800,
                                            fontFamily: AppThemeData.bold,
                                            fontSize: 14),
                                      ),
                                      const SizedBox(
                                        height: 5,
                                      ),
                                      TextFormField(
                                        keyboardType: TextInputType.text,
                                        textCapitalization:
                                            TextCapitalization.sentences,
                                        maxLines: 1,
                                        controller:
                                            controller.minPriceController.value,
                                        textInputAction: TextInputAction.done,
                                        style: TextStyle(
                                            fontSize: 14,
                                            color: themeChange.getThem()
                                                ? AppThemeData.grey50
                                                : AppThemeData.grey900,
                                            fontFamily: AppThemeData.medium),
                                        decoration: InputDecoration(
                                          errorStyle: const TextStyle(
                                              color: Colors.red),
                                          filled: true,
                                          fillColor: themeChange.getThem()
                                              ? AppThemeData.grey800
                                              : AppThemeData.grey100,
                                          prefixIcon: Padding(
                                            padding: const EdgeInsets.all(14),
                                            child: Text(Constant
                                                .currencyModel!.symbol
                                                .toString()),
                                          ),
                                          disabledBorder: OutlineInputBorder(
                                            borderRadius:
                                                const BorderRadius.all(
                                                    Radius.circular(30)),
                                            borderSide: BorderSide(
                                                color: themeChange.getThem()
                                                    ? AppThemeData.grey200
                                                    : AppThemeData.grey700,
                                                width: 1),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius:
                                                const BorderRadius.all(
                                                    Radius.circular(30)),
                                            borderSide: BorderSide(
                                                color: themeChange.getThem()
                                                    ? AppThemeData.primary300
                                                    : AppThemeData.primary300,
                                                width: 1),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius:
                                                const BorderRadius.all(
                                                    Radius.circular(30)),
                                            borderSide: BorderSide(
                                                color: themeChange.getThem()
                                                    ? AppThemeData.grey200
                                                    : AppThemeData.grey700,
                                                width: 1),
                                          ),
                                          errorBorder: OutlineInputBorder(
                                            borderRadius:
                                                const BorderRadius.all(
                                                    Radius.circular(30)),
                                            borderSide: BorderSide(
                                                color: themeChange.getThem()
                                                    ? AppThemeData.grey200
                                                    : AppThemeData.grey700,
                                                width: 1),
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius:
                                                const BorderRadius.all(
                                                    Radius.circular(30)),
                                            borderSide: BorderSide(
                                                color: themeChange.getThem()
                                                    ? AppThemeData.grey200
                                                    : AppThemeData.grey700,
                                                width: 1),
                                          ),
                                          hintText: "Min Price".tr,
                                          hintStyle: TextStyle(
                                            fontSize: 14,
                                            color: themeChange.getThem()
                                                ? AppThemeData.grey700
                                                : AppThemeData.grey700,
                                            fontFamily: AppThemeData.regular,
                                          ),
                                        ),
                                      )
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16),
                                  child: Center(
                                    child: Text(
                                      "-",
                                      style: TextStyle(
                                          color: themeChange.getThem()
                                              ? AppThemeData.grey100
                                              : AppThemeData.grey800,
                                          fontFamily: AppThemeData.medium,
                                          fontSize: 30),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Max Price",
                                        style: TextStyle(
                                            color: themeChange.getThem()
                                                ? AppThemeData.grey100
                                                : AppThemeData.grey800,
                                            fontFamily: AppThemeData.bold,
                                            fontSize: 14),
                                      ),
                                      const SizedBox(
                                        height: 5,
                                      ),
                                      TextFormField(
                                        textCapitalization:
                                            TextCapitalization.sentences,
                                        maxLines: 1,
                                        controller:
                                            controller.maxPriceController.value,
                                        textInputAction: TextInputAction.done,
                                        keyboardType: TextInputType.number,
                                        style: TextStyle(
                                            fontSize: 14,
                                            color: themeChange.getThem()
                                                ? AppThemeData.grey50
                                                : AppThemeData.grey900,
                                            fontFamily: AppThemeData.medium),
                                        decoration: InputDecoration(
                                          errorStyle: const TextStyle(
                                              color: Colors.red),
                                          filled: true,
                                          fillColor: themeChange.getThem()
                                              ? AppThemeData.grey800
                                              : AppThemeData.grey100,
                                          prefixIcon: Padding(
                                            padding: const EdgeInsets.all(14),
                                            child: Text(Constant
                                                .currencyModel!.symbol
                                                .toString()),
                                          ),
                                          disabledBorder: OutlineInputBorder(
                                            borderRadius:
                                                const BorderRadius.all(
                                                    Radius.circular(30)),
                                            borderSide: BorderSide(
                                                color: themeChange.getThem()
                                                    ? AppThemeData.grey200
                                                    : AppThemeData.grey700,
                                                width: 1),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius:
                                                const BorderRadius.all(
                                                    Radius.circular(30)),
                                            borderSide: BorderSide(
                                                color: themeChange.getThem()
                                                    ? AppThemeData.primary300
                                                    : AppThemeData.primary300,
                                                width: 1),
                                          ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius:
                                                const BorderRadius.all(
                                                    Radius.circular(30)),
                                            borderSide: BorderSide(
                                                color: themeChange.getThem()
                                                    ? AppThemeData.grey200
                                                    : AppThemeData.grey700,
                                                width: 1),
                                          ),
                                          errorBorder: OutlineInputBorder(
                                            borderRadius:
                                                const BorderRadius.all(
                                                    Radius.circular(30)),
                                            borderSide: BorderSide(
                                                color: themeChange.getThem()
                                                    ? AppThemeData.grey200
                                                    : AppThemeData.grey700,
                                                width: 1),
                                          ),
                                          border: OutlineInputBorder(
                                            borderRadius:
                                                const BorderRadius.all(
                                                    Radius.circular(30)),
                                            borderSide: BorderSide(
                                                color: themeChange.getThem()
                                                    ? AppThemeData.grey200
                                                    : AppThemeData.grey700,
                                                width: 1),
                                          ),
                                          hintText: "Max Price".tr,
                                          hintStyle: TextStyle(
                                            fontSize: 14,
                                            color: themeChange.getThem()
                                                ? AppThemeData.grey700
                                                : AppThemeData.grey700,
                                            fontFamily: AppThemeData.regular,
                                          ),
                                        ),
                                      )
                                    ],
                                  ),
                                ),
                              ],
                            )
                          ],
                        ),
                      ),
                    ),
                    bottomNavigationBar: Container(
                      color: themeChange.getThem()
                          ? AppThemeData.grey900
                          : AppThemeData.grey50,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 20),
                        child: Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () {
                                  controller.selectedDepartureTime.clear();
                                  controller.verifyDriver.value = false;
                                  controller.isWoman.value = false;
                                  controller.minPriceController.value.text =
                                      "1";
                                  controller.maxPriceController.value.text =
                                      "10000";
                                  controller.currentRangeValues =
                                      const RangeValues(1, 10000).obs;
                                  controller.searchRide();
                                  Get.back();
                                },
                                child: Text(
                                  "Clear all".tr,
                                  style: TextStyle(
                                      color: themeChange.getThem()
                                          ? AppThemeData.primary300
                                          : AppThemeData.primary300,
                                      fontFamily: AppThemeData.bold,
                                      fontSize: 16),
                                ),
                              ),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              child: RoundedButtonFill(
                                title: "Show Results".tr,
                                width: 32,
                                color: AppThemeData.primary300,
                                textColor: AppThemeData.grey50,
                                onPress: () async {
                                  controller.filterBookings(
                                      timeSlots:
                                          controller.selectedDepartureTime,
                                      womenOnly: controller.isWoman.value,
                                      verifyDrivers:
                                          controller.verifyDriver.value,
                                      maxPrice: double.parse(controller
                                          .maxPriceController.value.text),
                                      minPrice: double.parse(controller
                                          .minPriceController.value.text));
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ));
              });
        },
      ),
    );
  }
}