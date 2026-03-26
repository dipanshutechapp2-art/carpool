import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:poolmate/app/chat/chat_screen.dart';
import 'package:poolmate/app/comment_section/comment_screen_main.dart';
import 'package:poolmate/app/myride/booked_details_screen.dart';
import 'package:poolmate/app/myride/offered_ride_tab.dart';
import 'package:poolmate/app/myride/published_details_screen.dart';
import 'package:poolmate/app/offer_ride/offer_ride.dart';
import 'package:poolmate/app/offer_ride_search/find_rider.dart';
import 'package:poolmate/app/prefered_route/prefred_route_screen.dart';
import 'package:poolmate/app/rating_view_screen/rating_view_screen.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/controller/myride_controller.dart';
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
import 'package:poolmate/utils/recuring_tab.dart';
import 'package:provider/provider.dart';

class MyRideScreen extends StatelessWidget {
  const MyRideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);

    return GetX(
        init: MyRideController(),
        builder: (controller) {
          return controller.isLoading.value
              ? Constant.loader()
              : DefaultTabController(
                  length: 5,
                  child: Scaffold(
                    backgroundColor: themeChange.getThem()
                        ? AppThemeData.grey800
                        : AppThemeData.grey100,
                    appBar: AppBar(
                      backgroundColor: themeChange.getThem()
                          ? AppThemeData.grey900
                          : AppThemeData.grey50,
                      centerTitle: false,
                      automaticallyImplyLeading: false,
                      title: Text(
                        "My Rides".tr,
                        style: TextStyle(
                            color: themeChange.getThem()
                                ? AppThemeData.grey100
                                : AppThemeData.grey800,
                            fontFamily: AppThemeData.bold,
                            fontSize: 18),
                      ),
                      elevation: 0,
                      bottom: TabBar(
                        isScrollable: true,
                        tabAlignment: TabAlignment.start,
                        unselectedLabelColor: themeChange.getThem()
                            ? AppThemeData.grey50
                            : AppThemeData.grey900,
                        labelColor: AppThemeData.primary300,
                        indicatorColor: AppThemeData.primary300,
                        tabs: [
                          Tab(
                            text: 'Offered Rides',
                          ),
                          Tab(
                            text: 'Booked'.tr,
                          ),
                          Tab(
                            text: 'Recurring Rides'.tr,
                          ),
                          Tab(
                            text: 'Publishes'.tr,
                          ),
                          Tab(
                            text: 'Prefered Rides'.tr,
                          ),
                        ],
                      ),
                    ),
                    body: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      child: TabBarView(
                        children: [
                          // OfferedRidesScreen(userId: '', viewType: 'toUser',),
                          OfferedRideTab(),
                          if (controller.myBooking.isEmpty)
                            Constant.showEmptyView(
                                message: "Booking Not found".tr)
                          else
                            RefreshIndicator(
                              onRefresh: () => controller.getBookedRight(),
                              child: ListView.builder(
                                shrinkWrap: true,
                                itemCount: controller.myBooking.length,
                                itemBuilder: (context, index) {
                                  BookingModel bookingModel =
                                      controller.myBooking[index];
                                  return FutureBuilder<BookedUserModel?>(
                                      future: FireStoreUtils.getMyBookingUser(
                                          bookingModel),
                                      builder: (context, snapshot) {
                                        switch (snapshot.connectionState) {
                                          case ConnectionState.waiting:
                                            return const SizedBox();
                                          case ConnectionState.done:
                                            if (snapshot.hasError) {
                                              return Text(
                                                  snapshot.error.toString());
                                            } else {
                                              BookedUserModel?
                                                  bookingUserModel =
                                                  snapshot.data;
                                              StopOverModel? stopOverModel =
                                                  bookingUserModel!.stopOver;
                                              return InkWell(
                                                onTap: () {
                                                  Get.to(
                                                          const BookedDetailsScreen(),
                                                          arguments: {
                                                        "bookingModel":
                                                            bookingModel,
                                                        "bookingUserModel":
                                                            bookingUserModel
                                                      })!
                                                      .then(
                                                    (value) {
                                                      controller
                                                          .getBookedRight();
                                                    },
                                                  );
                                                },
                                                child: Padding(
                                                  padding: const EdgeInsets
                                                      .symmetric(vertical: 5),
                                                  child: Container(
                                                    decoration: BoxDecoration(
                                                      color: themeChange
                                                              .getThem()
                                                          ? AppThemeData.grey900
                                                          : AppThemeData.grey50,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              8),
                                                    ),
                                                    child: Padding(
                                                      padding:
                                                          const EdgeInsets.all(
                                                              20),
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Column(
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .start,
                                                            children: [
                                                              Row(
                                                                children: [
                                                                  Expanded(
                                                                    child:
                                                                        Column(
                                                                      crossAxisAlignment:
                                                                          CrossAxisAlignment
                                                                              .start,
                                                                      children: [
                                                                        RichText(
                                                                          text:
                                                                              TextSpan(
                                                                            style:
                                                                                Theme.of(context).textTheme.bodyLarge,
                                                                            children: [
                                                                              WidgetSpan(child: Constant.getCityName(themeChange, Location(lat: stopOverModel!.startLocation!.lat, lng: stopOverModel.startLocation!.lng))),
                                                                              WidgetSpan(
                                                                                child: Padding(
                                                                                  padding: const EdgeInsets.symmetric(horizontal: 10),
                                                                                  child: SvgPicture.asset("assets/icons/ic_right_arrow.svg"),
                                                                                ),
                                                                              ),
                                                                              WidgetSpan(child: Constant.getCityName(themeChange, Location(lat: stopOverModel.endLocation!.lat, lng: stopOverModel.endLocation!.lng)))
                                                                            ],
                                                                          ),
                                                                        ),
                                                                        Text(
                                                                          Constant.amountShow(
                                                                              amount: stopOverModel.price.toString()),
                                                                          maxLines:
                                                                              1,
                                                                          style:
                                                                              TextStyle(
                                                                            color: themeChange.getThem()
                                                                                ? AppThemeData.grey100
                                                                                : AppThemeData.grey800,
                                                                            fontSize:
                                                                                16,
                                                                            overflow:
                                                                                TextOverflow.ellipsis,
                                                                            fontFamily:
                                                                                AppThemeData.bold,
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                  RoundedButtonFill(
                                                                    title: bookingModel.status ==
                                                                            Constant
                                                                                .placed
                                                                        ? "Accepted"
                                                                        : bookingModel
                                                                            .status
                                                                            .toString()
                                                                            .toUpperCase(),
                                                                    color: bookingModel.status ==
                                                                            Constant
                                                                                .placed
                                                                        ? AppThemeData
                                                                            .secondary300
                                                                        : AppThemeData
                                                                            .success400,
                                                                    width: 22,
                                                                    height: 4,
                                                                    fontSizes:
                                                                        12,
                                                                    textColor: bookingModel.status ==
                                                                            Constant
                                                                                .placed
                                                                        ? AppThemeData
                                                                            .secondary600
                                                                        : AppThemeData
                                                                            .grey50,
                                                                    onPress:
                                                                        () {},
                                                                  ),
                                                                ],
                                                              ),
                                                              const SizedBox(
                                                                height: 20,
                                                              ),
                                                              Row(
                                                                children: [
                                                                  Expanded(
                                                                    child: Row(
                                                                      children: [
                                                                        SvgPicture
                                                                            .asset(
                                                                          "assets/icons/ic_calender.svg",
                                                                          height:
                                                                              18,
                                                                          width:
                                                                              18,
                                                                          colorFilter: ColorFilter.mode(
                                                                              themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700,
                                                                              BlendMode.srcIn),
                                                                        ),
                                                                        const SizedBox(
                                                                          width:
                                                                              10,
                                                                        ),
                                                                        Text(
                                                                          Constant.timestampToDate(
                                                                              bookingModel.departureDateTime!),
                                                                          maxLines:
                                                                              1,
                                                                          style:
                                                                              TextStyle(
                                                                            color: themeChange.getThem()
                                                                                ? AppThemeData.grey200
                                                                                : AppThemeData.grey700,
                                                                            fontSize:
                                                                                14,
                                                                            overflow:
                                                                                TextOverflow.ellipsis,
                                                                            fontFamily:
                                                                                AppThemeData.medium,
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                  const SizedBox(
                                                                    width: 10,
                                                                  ),
                                                                  Expanded(
                                                                    child: Row(
                                                                      children: [
                                                                        SvgPicture
                                                                            .asset(
                                                                          "assets/icons/ic_time.svg",
                                                                          height:
                                                                              18,
                                                                          width:
                                                                              18,
                                                                          colorFilter: ColorFilter.mode(
                                                                              themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700,
                                                                              BlendMode.srcIn),
                                                                        ),
                                                                        const SizedBox(
                                                                          width:
                                                                              10,
                                                                        ),
                                                                        Text(
                                                                          Constant.timestampToTime(
                                                                              bookingModel.departureDateTime!),
                                                                          maxLines:
                                                                              1,
                                                                          style:
                                                                              TextStyle(
                                                                            color: themeChange.getThem()
                                                                                ? AppThemeData.grey200
                                                                                : AppThemeData.grey700,
                                                                            fontSize:
                                                                                14,
                                                                            overflow:
                                                                                TextOverflow.ellipsis,
                                                                            fontFamily:
                                                                                AppThemeData.medium,
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                              const SizedBox(
                                                                height: 10,
                                                              ),
                                                              Row(
                                                                children: [
                                                                  Expanded(
                                                                    child: Row(
                                                                      children: [
                                                                        SvgPicture
                                                                            .asset(
                                                                          "assets/icons/ic_user_icon.svg",
                                                                          height:
                                                                              18,
                                                                          width:
                                                                              18,
                                                                          colorFilter: ColorFilter.mode(
                                                                              themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700,
                                                                              BlendMode.srcIn),
                                                                        ),
                                                                        const SizedBox(
                                                                          width:
                                                                              10,
                                                                        ),
                                                                        Text(
                                                                          "${bookingUserModel.bookedSeat} Passenger",
                                                                          maxLines:
                                                                              1,
                                                                          style:
                                                                              TextStyle(
                                                                            color: themeChange.getThem()
                                                                                ? AppThemeData.grey200
                                                                                : AppThemeData.grey700,
                                                                            fontSize:
                                                                                14,
                                                                            overflow:
                                                                                TextOverflow.ellipsis,
                                                                            fontFamily:
                                                                                AppThemeData.medium,
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                  const SizedBox(
                                                                    width: 10,
                                                                  ),
                                                                  Expanded(
                                                                    child:
                                                                        SingleChildScrollView(
                                                                      scrollDirection:
                                                                          Axis.horizontal,
                                                                      child:
                                                                          Row(
                                                                        children: [
                                                                          SvgPicture
                                                                              .asset(
                                                                            "assets/icons/ic_wallet.svg",
                                                                            height:
                                                                                18,
                                                                            width:
                                                                                18,
                                                                            colorFilter:
                                                                                ColorFilter.mode(themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700, BlendMode.srcIn),
                                                                          ),
                                                                          const SizedBox(
                                                                            width:
                                                                                10,
                                                                          ),
                                                                          Text(
                                                                            "${bookingUserModel.paymentType}",
                                                                            maxLines:
                                                                                1,
                                                                            style:
                                                                                TextStyle(
                                                                              color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700,
                                                                              fontSize: 14,
                                                                              overflow: TextOverflow.ellipsis,
                                                                              fontFamily: AppThemeData.medium,
                                                                            ),
                                                                          ),
                                                                          Text(
                                                                            " (${bookingUserModel.paymentStatus == true ? "Paid" : "UnPaid"})",
                                                                            style: TextStyle(
                                                                                color: bookingUserModel.paymentStatus == true ? AppThemeData.success400 : AppThemeData.warning300,
                                                                                fontFamily: AppThemeData.bold,
                                                                                fontSize: 14),
                                                                          ),
                                                                        ],
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ],
                                                              )
                                                            ],
                                                          ),
                                                          const Padding(
                                                            padding: EdgeInsets
                                                                .symmetric(
                                                                    vertical:
                                                                        10),
                                                            child: Divider(),
                                                          ),
                                                          FutureBuilder<
                                                                  UserModel?>(
                                                              future: FireStoreUtils
                                                                  .getUserProfile(
                                                                      bookingModel
                                                                          .createdBy
                                                                          .toString()),
                                                              builder: (context,
                                                                  snapshot) {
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
                                                                    } else if (snapshot
                                                                            .data ==
                                                                        null) {
                                                                      return const SizedBox();
                                                                    } else {
                                                                      UserModel?
                                                                          userModel =
                                                                          snapshot
                                                                              .data;

                                                                      return Row(
                                                                        children: [
                                                                          Stack(
                                                                            children: [
                                                                              ClipRRect(
                                                                                borderRadius: BorderRadius.circular(60),
                                                                                child: NetworkImageWidget(
                                                                                  imageUrl: userModel!.profilePic.toString(),
                                                                                  fit: BoxFit.cover,
                                                                                  height: Responsive.width(10, context),
                                                                                  width: Responsive.width(10, context),
                                                                                ),
                                                                              ),
                                                                              Positioned(bottom: 0, right: 0, child: SvgPicture.asset("assets/icons/ic_verify.svg"))
                                                                            ],
                                                                          ),
                                                                          const SizedBox(
                                                                            width:
                                                                                10,
                                                                          ),
                                                                          Expanded(
                                                                            child:
                                                                                Column(
                                                                              crossAxisAlignment: CrossAxisAlignment.start,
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
                                                                          const SizedBox(
                                                                            width:
                                                                                5,
                                                                          ),
                                                                          bookingModel.womenOnly == false
                                                                              ? const SizedBox()
                                                                              : SvgPicture.asset(
                                                                                  "assets/icons/ic_woman_icon.svg",
                                                                                  colorFilter: ColorFilter.mode(themeChange.getThem() ? Colors.pink : Colors.pink, BlendMode.srcIn),
                                                                                ),
                                                                          const SizedBox(
                                                                            width:
                                                                                10,
                                                                          ),

                                                                          InkWell(
                                                                            onTap:
                                                                                () async {
                                                                              await Constant.makePhoneCall("${userModel.countryCode.toString()} ${userModel.phoneNumber.toString()}");
                                                                            },
                                                                            child:
                                                                                SvgPicture.asset(
                                                                              "assets/icons/ic_call.svg",
                                                                            ),
                                                                          ),
                                                                          const SizedBox(
                                                                            width:
                                                                                10,
                                                                          ),
                                                                          InkWell(
                                                                            onTap:
                                                                                () {
                                                                              Get.to(const ChatScreen(), arguments: {
                                                                                "receiverModel": userModel,
                                                                              });
                                                                            },
                                                                            child:
                                                                                SvgPicture.asset(
                                                                              "assets/icons/ic_chat.svg",
                                                                            ),
                                                                          )
                                                                        ],
                                                                      );
                                                                    }
                                                                  default:
                                                                    return Text(
                                                                        'Error'
                                                                            .tr);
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
                                            return Text('Error'.tr);
                                        }
                                      });
                                },
                              ),
                            ),

                          RecurringRidesScreen(),
                          if (controller.publisherBooking.isEmpty)
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Center(
                                  child: Text(
                                    "No Published Ride Found".tr,
                                    style: TextStyle(
                                      fontSize: 18,
                                      color: themeChange.getThem()
                                          ? AppThemeData.grey200
                                          : AppThemeData.grey700,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          else
                            RefreshIndicator(
                              onRefresh: () => controller.getBookedRight(),
                              child: ListView.builder(
                                shrinkWrap: true,
                                itemCount: controller.publisherBooking.length,
                                itemBuilder: (context, index) {
                                  BookingModel bookingModel =
                                      controller.publisherBooking[index];
                                      
                                  // ======== MODIFICATION START 1: Condition Logic ========
                                  // Condition to check if the ride is new and active
                                  final bool isNewAndActive = bookingModel.publish == true &&
                                      (bookingModel.departureDateTime?.toDate().isAfter(DateTime.now()) ?? false);
                                  // ======== MODIFICATION END 1 ========

                                  return InkWell(
                                    onTap: () {
                                      Get.to(const PublishedDetailsScreen(),
                                              arguments: {
                                            "bookingModel": bookingModel
                                          })!
                                          .then(
                                        (value) {
                                          if (value == true) {
                                            controller.getBookedRight();
                                          }
                                        },
                                      );
                                    },
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(vertical: 5), // Added margin for spacing
                                    // ======== MODIFICATION START 2: Card Styling ========
                                    // Apply conditional background and border
                                    decoration: BoxDecoration(
                                      color: isNewAndActive
                                          ? (themeChange.getThem() ? const Color(0xff2a200a) : AppThemeData.grey200) // Highlight color
                                          : (themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey100), // Default color
                                      borderRadius: BorderRadius.circular(12),
                                      border: isNewAndActive
                                          ? Border.all(color: AppThemeData.primary300, width: 1.5)
                                          : null,
                                    ),
                                    // ======== MODIFICATION END 2 ========
                                    child: Padding(
                                      padding: const EdgeInsets.all(20),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              RichText(
                                                text: TextSpan(
                                                  style: Theme.of(context).textTheme.bodyLarge,
                                                  children: [
                                                    WidgetSpan(
                                                        child: Constant.getCityName(
                                                            themeChange,
                                                            Location(
                                                                lat: bookingModel
                                                                    .pickupLocation!
                                                                    .geometry!
                                                                    .location!
                                                                    .lat,
                                                                lng: bookingModel
                                                                    .pickupLocation!
                                                                    .geometry!
                                                                    .location!
                                                                    .lng))),
                                                    WidgetSpan(
                                                      child: Padding(
                                                        padding: const EdgeInsets
                                                            .symmetric(
                                                            horizontal:
                                                                10),
                                                        child: SvgPicture.asset(
                                                            "assets/icons/ic_right_arrow.svg"),
                                                      ),
                                                    ),
                                                    WidgetSpan(
                                                        child: Constant.getCityName(
                                                            themeChange,
                                                            Location(
                                                                lat: bookingModel
                                                                    .dropLocation!
                                                                    .geometry!
                                                                    .location!
                                                                    .lat,
                                                                lng: bookingModel
                                                                    .dropLocation!
                                                                    .geometry!
                                                                    .location!
                                                                    .lng)))
                                                  ],
                                                ),
                                              ),
                                              Text(
                                                '${Constant.amountShow(amount: bookingModel.pricePerSeat.toString())} / Seat',
                                                maxLines: 1,
                                                overflow:
                                                    TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: themeChange
                                                          .getThem()
                                                      ? AppThemeData.grey100
                                                      : AppThemeData
                                                          .grey800,
                                                  fontSize: 16,
                                                  fontFamily:
                                                      AppThemeData.bold,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(
                                            height: 10,
                                          ),
                                    
                                          if (bookingModel.isRecurringRide == true &&
                                              bookingModel.recurringDaysTime != null &&
                                              bookingModel.recurringDaysTime!.isNotEmpty)
                                            Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                WeekdayIndicator(
                                                  activeDays: bookingModel.recurringDaysTime!,
                                                  themeChange: themeChange,
                                                ),
                                                const SizedBox(height: 10),
                                                Row(
                                                  children: [
                                                    Icon(Icons.access_time, size: 16, color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600),
                                                    const SizedBox(width: 8),
                                                    Text(
                                                      'Weekly at ${_formatTimeOfDayString(bookingModel.recurringDaysTime!.values.first, context)}',
                                                      style: TextStyle(
                                                        fontSize: 14,
                                                        fontFamily: AppThemeData.medium,
                                                        color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            )
                                          else
                                            Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                          vertical: 4),
                                                  child: Row(
                                                    children: [
                                                      SvgPicture.asset(
                                                        "assets/icons/ic_calender.svg",
                                                        height: 18,
                                                        width: 18,
                                                        colorFilter:
                                                            ColorFilter.mode(
                                                                themeChange
                                      .getThem()
                                                                    ? AppThemeData
                                      .grey200
                                                                    : AppThemeData
                                      .grey700,
                                                                BlendMode.srcIn),
                                                      ),
                                                      const SizedBox(
                                                        width: 10,
                                                      ),
                                                      Text(
                                                        Constant.timestampToDate(
                                                            bookingModel
                                                                .departureDateTime!),
                                                        maxLines: 1,
                                                        style: TextStyle(
                                                          color: themeChange
                                                                  .getThem()
                                                              ? AppThemeData
                                                                  .grey200
                                                              : AppThemeData
                                                                  .grey700,
                                                          fontSize: 14,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          fontFamily:
                                                              AppThemeData.medium,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                          vertical: 4),
                                                  child: Row(
                                                    children: [
                                                      SvgPicture.asset(
                                                        "assets/icons/ic_time.svg",
                                                        height: 18,
                                                        width: 18,
                                                        colorFilter:
                                                            ColorFilter.mode(
                                                                themeChange
                                      .getThem()
                                                                    ? AppThemeData
                                      .grey200
                                                                    : AppThemeData
                                      .grey700,
                                                                BlendMode.srcIn),
                                                      ),
                                                      const SizedBox(
                                                        width: 10,
                                                      ),
                                                      Text(
                                                        Constant.timestampToTime(
                                                            bookingModel
                                                                .departureDateTime!),
                                                        maxLines: 1,
                                                        style: TextStyle(
                                                          color: themeChange
                                                                  .getThem()
                                                              ? AppThemeData
                                                                  .grey200
                                                              : AppThemeData
                                                                  .grey700,
                                                          fontSize: 14,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          fontFamily:
                                                              AppThemeData.medium,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          const SizedBox(
                                            height: 5,
                                          ),
                                          Padding(
                                            padding:
                                                const EdgeInsets.symmetric(
                                                    vertical: 4),
                                            child: Row(
                                              children: [
                                                SvgPicture.asset(
                                                  "assets/icons/ic_user_icon.svg",
                                                  height: 18,
                                                  width: 18,
                                                  colorFilter:
                                                      ColorFilter.mode(
                                                          themeChange
                                                                  .getThem()
                                                              ? AppThemeData
                                                                  .grey200
                                                              : AppThemeData
                                                                  .grey700,
                                                          BlendMode.srcIn),
                                                ),
                                                const SizedBox(
                                                  width: 10,
                                                ),
                                                Text(
                                                  "${bookingModel.bookedSeat} Seats Booked"
                                                      .tr,
                                                  maxLines: 1,
                                                  style: TextStyle(
                                                    color: themeChange
                                                            .getThem()
                                                        ? AppThemeData
                                                            .grey200
                                                        : AppThemeData
                                                            .grey700,
                                                    fontSize: 14,
                                                    overflow: TextOverflow
                                                        .ellipsis,
                                                    fontFamily:
                                                        AppThemeData.medium,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          
                                          // ======== MODIFICATION START 3: Find Rider Button ========
                                          // Conditionally show the button with a divider
                                          if (isNewAndActive)
                                            Padding(
                                              padding: const EdgeInsets.only(top: 15.0),
                                              child: Column(
                                                children: [
                                                  const Divider(),
                                                  const SizedBox(height: 15),
                                                  Center(
                                                    child:      RoundedButtonFill(
                                                      title: "Find Rider".tr,
                                                      color: AppThemeData
                                                          .primary300,
                                                      width: 26,
                                                      height: 4,
                                                      fontSizes: 12,
                                                      textColor:
                                                          AppThemeData.grey50,
                                                      onPress: () {
                                                        Get.to(FilteredPassengerSearchHistoryScreen(
                                                            rideModel:
                                                                bookingModel));
                                                        // print('publisher id is ${controller.myBooking.}')
                                                        print(
                                                            "Find Rider ${controller.publisherBooking.map((e) => e.toJson()).toList()}");

                                                        // Navigate to tracking screen
                                                      },
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          // ======== MODIFICATION END 3 ========
                                        ],
                                      ),
                                    ),
                                  ), );
                                },
                              ),
                            ),
                         
                          PreferredRoutesScreen(
                            showAppBar: false,
                          )
                        ],
                      ),
                    ),
                  ),
                );
        });
  }
  
  String _formatTimeOfDayString(String timeOfDayString, BuildContext context) {
    final regex = RegExp(r'TimeOfDay\((\d{2}):(\d{2})\)');
    final match = regex.firstMatch(timeOfDayString);

    if (match != null && match.groupCount == 2) {
      final hour = int.parse(match.group(1)!);
      final minute = int.parse(match.group(2)!);
      final time = TimeOfDay(hour: hour, minute: minute);
      return time.format(context);
    }
    return timeOfDayString; 
  }
}