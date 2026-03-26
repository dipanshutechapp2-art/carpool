import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:poolmate/app/chat/chat_screen.dart';
import 'package:poolmate/app/home_screen/image_view_screen.dart';
import 'package:poolmate/app/home_screen/route_view_screen.dart';
import 'package:poolmate/app/rating_view_screen/rating_view_screen.dart';
import 'package:poolmate/app/wallet_screen/select_payment_method_screen.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/constant/show_toast_dialog.dart';
import 'package:poolmate/controller/booking_deatils_controller.dart';
import 'package:poolmate/controller/home_controller.dart';
import 'package:poolmate/model/booking_model.dart';
import 'package:poolmate/model/map/geometry.dart';
import 'package:poolmate/model/stop_over_model.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:poolmate/themes/responsive.dart';
import 'package:poolmate/themes/round_button_fill.dart';
import 'package:poolmate/utils/dark_theme_provider.dart';
import 'package:poolmate/utils/network_image_widget.dart';
import 'package:poolmate/utils/recuring_tab.dart';
import 'package:provider/provider.dart';
import 'package:timelines_plus/timelines_plus.dart';

class BookingDetailsScreen extends StatelessWidget {
  const BookingDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    print('BookingDetailsScreen build method called');
    final themeChange = Provider.of<DarkThemeProvider>(context);

    // Extract arguments first. These will be passed to the controller's constructor.
    final Map<String, dynamic> arguments = Get.arguments ?? {};
    final BookingModel? bookingModel =
        arguments['bookingModel'] as BookingModel?; // Make nullable
    final StopOverModel? stopOverModel =
        arguments['stopOverModel'] as StopOverModel?; // Make nullable
    final bool isFromAllUserSearch = arguments['isFromallUserSearch'] ?? false;
    final Location? pickUpLocation = arguments['pickUpLocation'] as Location?;
    final Location? dropLocation = arguments['dropLocation'] as Location?;

    // Determine a unique tag for this controller instance based on booking ID.
    // If bookingModel is null, we can't create a tagged controller right away.
    // This is the tricky part. We need *some* way to ensure the controller gets its data.
    // We'll use a local variable to hold the controller.

    BookingDetailsController controller;

    // Try to find an existing controller if an ID is provided.
    // This is useful if you are navigating back to a screen that might already have a controller instance.
    if (bookingModel?.id != null &&
        bookingModel!.id!.isNotEmpty &&
        Get.isRegistered<BookingDetailsController>(tag: bookingModel.id)) {
      controller = Get.find<BookingDetailsController>(tag: bookingModel.id);
      print(
          'BookingDetailsScreen: Found existing controller with tag: ${bookingModel.id}');
      // If found, and arguments are new, you might want to refresh its data
      // For simplicity, we'll assume constructor handles initial setup.
    } else {
      // If no ID or no existing controller, create a new one with the provided arguments.
      // The tag is important to avoid conflicts if multiple detail screens are open.
      controller = Get.put(
        BookingDetailsController(
          initialBookingModel: bookingModel,
          initialStopOverModel: stopOverModel,
          fromAllUserSearch: isFromAllUserSearch,
          initialPickUpLocation: pickUpLocation,
          initialDropLocation: dropLocation,
        ),
        tag: bookingModel
            ?.id, // Use the bookingModel.id as the tag. Can be null initially if no bookingModel
      );
      print(
          'BookingDetailsScreen: Creating new controller with tag: ${bookingModel?.id}');
    }

    return Obx(() {
      print(
          'BookingDetailsScreen rebuild inside Obx. isLoading: ${controller.isLoading.value}');
      print(
          'Controller booking model status: ${controller.bookingModel.value.status}');

      // Conditional rendering based on loading state and data validity
      if (controller.isLoading.value) {
        return Scaffold(
          appBar: AppBar(
            backgroundColor: themeChange.getThem()
                ? AppThemeData.grey900
                : AppThemeData.grey50, // Changed to dynamic theme color
            centerTitle: false,
            titleSpacing: 0,
            leading: InkWell(
              onTap: () {
                Get.back();
              },
              child: Icon(
                Icons.chevron_left_outlined,
                color: themeChange.getThem()
                    ? AppThemeData.grey50
                    : AppThemeData.grey900,
              ),
            ),
            title: Text(
              "Ride Details".tr,
              style: TextStyle(
                  color: themeChange.getThem()
                      ? AppThemeData.grey100
                      : AppThemeData.grey800,
                  fontFamily: AppThemeData.semiBold,
                  fontSize: 16),
            ),
            elevation: 0,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(4.0),
              child: Container(
                color: themeChange.getThem()
                    ? AppThemeData.grey700
                    : AppThemeData.grey200, // Changed to dynamic theme color
                height: 4.0,
              ),
            ),
          ),
          body: Constant.loader(), // Show loader while fetching data
        );
      }

      // If not loading, check if essential data is still missing (meaning it wasn't passed or fetched)
      // This will catch cases where bookingModel.id was null from the start.
      if (controller.bookingModel.value.id == null ||
          controller.bookingModel.value.id!.isEmpty ||
          controller.stopOverModel.value.startLocation == null ||
          controller.stopOverModel.value.endLocation == null) {
        return Scaffold(
          backgroundColor: themeChange.getThem()
              ? AppThemeData.grey900
              : AppThemeData.grey50, // Changed to dynamic theme color
          appBar: AppBar(
            backgroundColor: themeChange.getThem()
                ? AppThemeData.grey900
                : AppThemeData.grey50, // Changed to dynamic theme color
            centerTitle: false,
            titleSpacing: 0,
            leading: InkWell(
              onTap: () {
                Get.back();
              },
              child: Icon(
                Icons.chevron_left_outlined,
                color: themeChange.getThem()
                    ? AppThemeData.grey50
                    : AppThemeData.grey900,
              ),
            ),
            title: Text(
              "Ride Details".tr,
              style: TextStyle(
                  color: themeChange.getThem()
                      ? AppThemeData.grey100
                      : AppThemeData.grey800,
                  fontFamily: AppThemeData.semiBold,
                  fontSize: 16),
            ),
            elevation: 0,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(4.0),
              child: Container(
                color: themeChange.getThem()
                    ? AppThemeData.grey700
                    : AppThemeData.grey200, // Changed to dynamic theme color
                height: 4.0,
              ),
            ),
          ),
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 64,
                  color: Colors.red[300],
                ),
                const SizedBox(height: 16),
                Text(
                  "Ride data not available or incomplete.".tr,
                  style: const TextStyle(fontSize: 16),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => Get.back(),
                  child: const Text('Go Back'),
                ),
              ],
            ),
          ),
        );
      }

      // If data is available and not loading, display the main content
      return Scaffold(
          backgroundColor: themeChange.getThem()
              ? AppThemeData.grey900
              : AppThemeData.grey50, //
          appBar: AppBar(
            backgroundColor: themeChange.getThem()
                ? AppThemeData.grey900
                : AppThemeData.grey50, // Changed to dynamic theme color
            centerTitle: false,
            titleSpacing: 0,
            leading: InkWell(
              onTap: () {
                Get.back();
              },
              child: Icon(
                Icons.chevron_left_outlined,
                color: themeChange.getThem()
                    ? AppThemeData.grey50
                    : AppThemeData.grey900,
              ),
            ),
            title: Text(
              "Ride Details".tr,
              style: TextStyle(
                  color: themeChange.getThem()
                      ? AppThemeData.grey100
                      : AppThemeData.grey800,
                  fontFamily: AppThemeData.semiBold,
                  fontSize: 16),
            ),
            elevation: 0,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(4.0),
              child: Container(
                color: themeChange.getThem()
                    ? AppThemeData.grey700
                    : AppThemeData.grey200, // Changed to dynamic theme color
                height: 4.0,
              ),
            ),
          ),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(
                        height: 10,
                      ),
                      Text(
                        "Trip info".tr,
                        maxLines: 1,
                        style: TextStyle(
                          color: themeChange.getThem()
                              ? AppThemeData.grey100
                              : AppThemeData.grey800,
                          fontSize: 16,
                          overflow: TextOverflow.ellipsis,
                          fontFamily: AppThemeData.bold,
                        ),
                      ),
                      const SizedBox(
                        height: 10,
                      ),
                      
                      // ======== MODIFICATION START ========
                      if (controller.bookingModel.value.isRecurringRide == true &&
                          controller.bookingModel.value.recurringDaysTime != null &&
                          controller.bookingModel.value.recurringDaysTime!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Weekly Schedule".tr,
                                style: TextStyle(
                                  color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                                  fontSize: 16,
                                  fontFamily: AppThemeData.bold,
                                ),
                              ),
                              const SizedBox(height: 12),
                              WeekdayIndicator(
                                activeDays: controller.bookingModel.value.recurringDaysTime!,
                                themeChange: themeChange,
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Icon(Icons.access_time, size: 20, color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Weekly at ${_formatTimeOfDayString(controller.bookingModel.value.recurringDaysTime!.values.first,)}',
                                    style: TextStyle(
                                      color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700,
                                      fontSize: 16,
                                      fontFamily: AppThemeData.medium,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              SvgPicture.asset(
                                "assets/icons/ic_calender.svg",
                                height: 20,
                                width: 20,
                                colorFilter: ColorFilter.mode(
                                    themeChange.getThem()
                                        ? AppThemeData.grey200
                                        : AppThemeData.grey700,
                                    BlendMode.srcIn),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                controller.bookingModel.value.departureDateTime != null
                                    ? Constant.timestampToDateTime(controller.bookingModel.value.departureDateTime!)
                                    : "No Date",
                                maxLines: 1,
                                style: TextStyle(
                                  color: themeChange.getThem()
                                      ? AppThemeData.grey200
                                      : AppThemeData.grey700,
                                  fontSize: 16,
                                  overflow: TextOverflow.ellipsis,
                                  fontFamily: AppThemeData.medium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      // ======== MODIFICATION  END ========
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            SvgPicture.asset(
                              "assets/icons/ic_calender.svg",
                              height: 20,
                              width: 20,
                              colorFilter: ColorFilter.mode(
                                  themeChange.getThem()
                                      ? AppThemeData.grey200
                                      : AppThemeData.grey700,
                                  BlendMode.srcIn),
                            ),
                            const SizedBox(
                              width: 10,
                            ),
                            Text(
                              controller.bookingModel.value.departureDateTime !=
                                      null
                                  ? Constant.timestampToDateTime(controller
                                      .bookingModel.value.departureDateTime!)
                                  : "No Date",
                              maxLines: 1,
                              style: TextStyle(
                                color: themeChange.getThem()
                                    ? AppThemeData.grey200
                                    : AppThemeData.grey700,
                                fontSize: 16,
                                overflow: TextOverflow.ellipsis,
                                fontFamily: AppThemeData.medium,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            SvgPicture.asset(
                              "assets/icons/ic_time.svg",
                              height: 20,
                              width: 20,
                              colorFilter: ColorFilter.mode(
                                  themeChange.getThem()
                                      ? AppThemeData.grey200
                                      : AppThemeData.grey700,
                                  BlendMode.srcIn),
                            ),
                            const SizedBox(
                              width: 10,
                            ),
                            Text(
                              controller.stopOverModel.value.duration?.text
                                      .toString() ??
                                  'N/A',
                              maxLines: 1,
                              style: TextStyle(
                                color: themeChange.getThem()
                                    ? AppThemeData.grey200
                                    : AppThemeData.grey700,
                                fontSize: 16,
                                overflow: TextOverflow.ellipsis,
                                fontFamily: AppThemeData.medium,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            SvgPicture.asset(
                              "assets/icons/ic_distance.svg",
                              height: 20,
                              width: 20,
                              colorFilter: ColorFilter.mode(
                                  themeChange.getThem()
                                      ? AppThemeData.grey200
                                      : AppThemeData.grey700,
                                  BlendMode.srcIn),
                            ),
                            const SizedBox(
                              width: 10,
                            ),
                            Text(
                              "${Constant.distanceCalculate(controller.stopOverModel.value.distance?.value.toString() ?? '0')} ${Constant.distanceType}",
                              maxLines: 1,
                              style: TextStyle(
                                color: themeChange.getThem()
                                    ? AppThemeData.grey200
                                    : AppThemeData.grey700,
                                fontSize: 16,
                                overflow: TextOverflow.ellipsis,
                                fontFamily: AppThemeData.medium,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            SvgPicture.asset(
                              "assets/icons/ic_luggage.svg",
                              height: 20,
                              width: 20,
                              colorFilter: ColorFilter.mode(
                                  themeChange.getThem()
                                      ? AppThemeData.grey200
                                      : AppThemeData.grey700,
                                  BlendMode.srcIn),
                            ),
                            const SizedBox(
                              width: 10,
                            ),
                            Text(
                              "${controller.bookingModel.value.luggageAllowed?.toString() ?? '0'} luggage",
                              maxLines: 1,
                              style: TextStyle(
                                color: themeChange.getThem()
                                    ? AppThemeData.grey200
                                    : AppThemeData.grey700,
                                fontSize: 16,
                                overflow: TextOverflow.ellipsis,
                                fontFamily: AppThemeData.medium,
                              ),
                            ),
                          ],
                        ),
                      ),
                      controller.bookingModel.value.twoPassengerMaxInBack ==
                              false
                          ? const SizedBox()
                          : Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  SvgPicture.asset(
                                    "assets/icons/ic_back_two.svg",
                                    height: 20,
                                    width: 20,
                                  ),
                                  const SizedBox(
                                    width: 10,
                                  ),
                                  Text(
                                    "2 Passengers Max in Back Seat",
                                    maxLines: 1,
                                    style: TextStyle(
                                      color: themeChange.getThem()
                                          ? AppThemeData.grey200
                                          : AppThemeData.grey700,
                                      fontSize: 16,
                                      overflow: TextOverflow.ellipsis,
                                      fontFamily: AppThemeData.medium,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 5),
                        child: Divider(),
                      ),
                      Timeline.tileBuilder(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        theme: TimelineThemeData(
                          nodePosition: 0,
                        ),
                        builder: TimelineTileBuilder.connected(
                          contentsAlign: ContentsAlign.basic,
                          indicatorBuilder: (context, index) {
                            return Container(
                              width: 8,
                              height: 8,
                              decoration: ShapeDecoration(
                                color: index == 0
                                    ? AppThemeData.warning50
                                    : AppThemeData.success100,
                                shape: const OvalBorder(),
                                shadows: [
                                  BoxShadow(
                                    color: index == 0
                                        ? AppThemeData.warning200
                                        : AppThemeData.success400,
                                    blurRadius: 0,
                                    offset: const Offset(0, 0),
                                    spreadRadius: 2,
                                  )
                                ],
                              ),
                            );
                          },
                          connectorBuilder: (context, index, connectorType) {
                            return const DashedLineConnector(
                              color: AppThemeData.grey300,
                              gap: 2,
                            );
                          },
                          contentsBuilder: (context, index) {
                            final startLocation =
                                controller.stopOverModel.value.startLocation;
                            final endLocation =
                                controller.stopOverModel.value.endLocation;

                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 14),
                              child: index == 0
                                  ? Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Constant.getCityName(
                                            themeChange,
                                            startLocation != null
                                                ? Location(
                                                    lat: startLocation.lat,
                                                    lng: startLocation.lng)
                                                : Location(lat: 0.0, lng: 0.0),
                                            style: TextStyle(
                                                color: themeChange.getThem()
                                                    ? AppThemeData.grey100
                                                    : AppThemeData.grey800,
                                                fontFamily: AppThemeData.bold,
                                                fontSize: 18)),
                                        Text(
                                          controller.stopOverModel.value
                                                  .startAddress ??
                                              'Pickup location unknown',
                                          maxLines: 2,
                                          style: TextStyle(
                                              color: themeChange.getThem()
                                                  ? AppThemeData.grey100
                                                  : AppThemeData.grey800,
                                              fontFamily: AppThemeData.regular,
                                              fontSize: 14),
                                        ),
                                        const SizedBox(
                                          height: 5,
                                        ),
                                        Row(
                                          children: [
                                            SvgPicture.asset(
                                              "assets/icons/ic_walk.svg",
                                              colorFilter:
                                                  const ColorFilter.mode(
                                                      AppThemeData.secondary300,
                                                      BlendMode.srcIn),
                                            ),
                                            const SizedBox(
                                              width: 10,
                                            ),
                                            Text(
                                              "${Constant.calculateDistance(startLocation != null ? Location(lat: startLocation.lat, lng: startLocation.lng) : Location(lat: 0.0, lng: 0.0), controller.homeController.pickUpLocation.value ?? Location(lat: 0.0, lng: 0.0)).toStringAsFixed(2)} ${Constant.distanceType} from your pickup location",
                                              maxLines: 1,
                                              style: TextStyle(
                                                color: themeChange.getThem()
                                                    ? AppThemeData.grey200
                                                    : AppThemeData.grey700,
                                                overflow: TextOverflow.ellipsis,
                                                fontFamily:
                                                    AppThemeData.regular,
                                              ),
                                            ),
                                          ],
                                        )
                                      ],
                                    )
                                  : Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Constant.getCityName(
                                            themeChange,
                                            endLocation != null
                                                ? Location(
                                                    lat: endLocation.lat,
                                                    lng: endLocation.lng)
                                                : Location(lat: 0.0, lng: 0.0),
                                            style: TextStyle(
                                                color: themeChange.getThem()
                                                    ? AppThemeData.grey100
                                                    : AppThemeData.grey800,
                                                fontFamily: AppThemeData.bold,
                                                fontSize: 18)),
                                        Text(
                                          controller.stopOverModel.value
                                                  .endAddress ??
                                              'Drop location unknown',
                                          maxLines: 2,
                                          style: TextStyle(
                                              color: themeChange.getThem()
                                                  ? AppThemeData.grey100
                                                  : AppThemeData.grey800,
                                              fontFamily: AppThemeData.regular,
                                              fontSize: 14),
                                        ),
                                        const SizedBox(
                                          height: 5,
                                        ),
                                        Row(
                                          children: [
                                            SvgPicture.asset(
                                              "assets/icons/ic_walk.svg",
                                              colorFilter:
                                                  const ColorFilter.mode(
                                                      AppThemeData.success400,
                                                      BlendMode.srcIn),
                                            ),
                                            const SizedBox(
                                              width: 10,
                                            ),
                                            GestureDetector(
                                              onTap: () {
                                                print("Drop location tapped");
                                                print(controller.homeController
                                                    .dropLocation.value
                                                    ?.toJson());
                                                print(
                                                    '${endLocation?.lat}, ${endLocation?.lng}');
                                              },
                                              child: Text(
                                                "${Constant.calculateDistance(endLocation != null ? Location(lat: endLocation.lat, lng: endLocation.lng) : Location(lat: 0.0, lng: 0.0), controller.homeController.dropLocation.value ?? Location(lat: 0.0, lng: 0.0)).toStringAsFixed(2)} ${Constant.distanceType} from your drop location",
                                                maxLines: 1,
                                                style: TextStyle(
                                                  color: themeChange.getThem()
                                                      ? AppThemeData.grey200
                                                      : AppThemeData.grey700,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  fontFamily:
                                                      AppThemeData.regular,
                                                ),
                                              ),
                                            ),
                                          ],
                                        )
                                      ],
                                    ),
                            );
                          },
                          itemCount: 2,
                        ),
                      ),
                      InkWell(
                        onTap: () {
                          Get.to(const RouteViewScreen(), arguments: {
                            "bookingModel": controller.bookingModel.value
                          });
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Icon(
                              Icons.map_outlined,
                              color: AppThemeData.primary300,
                            ),
                            const SizedBox(
                              width: 10,
                            ),
                            Text(
                              "View Route".tr,
                              maxLines: 1,
                              style: TextStyle(
                                color: themeChange.getThem()
                                    ? AppThemeData.primary300
                                    : AppThemeData.primary300,
                                fontSize: 16,
                                overflow: TextOverflow.ellipsis,
                                fontFamily: AppThemeData.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 5),
                        child: Divider(),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              "Seats Available".tr,
                              maxLines: 1,
                              style: TextStyle(
                                color: themeChange.getThem()
                                    ? AppThemeData.grey200
                                    : AppThemeData.grey700,
                                fontSize: 16,
                                overflow: TextOverflow.ellipsis,
                                fontFamily: AppThemeData.medium,
                              ),
                            ),
                          ),
                          Text(
                            "${(int.tryParse(controller.bookingModel.value.totalSeat.toString()) ?? 0) - (int.tryParse(controller.bookingModel.value.bookedSeat.toString()) ?? 0)}",
                            maxLines: 1,
                            style: TextStyle(
                              color: themeChange.getThem()
                                  ? AppThemeData.grey100
                                  : AppThemeData.grey800,
                              fontSize: 16,
                              overflow: TextOverflow.ellipsis,
                              fontFamily: AppThemeData.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(
                        height: 5,
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              "Price for one seat".tr,
                              maxLines: 1,
                              style: TextStyle(
                                color: themeChange.getThem()
                                    ? AppThemeData.grey200
                                    : AppThemeData.grey700,
                                fontSize: 16,
                                overflow: TextOverflow.ellipsis,
                                fontFamily: AppThemeData.medium,
                              ),
                            ),
                          ),
                          Text(
                            Constant.amountShow(
                                amount: controller.stopOverModel.value.price ??
                                    '0.0'),
                            maxLines: 1,
                            style: TextStyle(
                              color: themeChange.getThem()
                                  ? AppThemeData.grey100
                                  : AppThemeData.grey800,
                              fontSize: 16,
                              overflow: TextOverflow.ellipsis,
                              fontFamily: AppThemeData.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: PreferredSize(
                    preferredSize: const Size.fromHeight(4.0),
                    child: Container(
                      color: themeChange.getThem()
                          ? AppThemeData.grey800
                          : AppThemeData.grey100,
                      height: 8.0,
                    ),
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                  child: Row(
                    children: [
                      Stack(
                        children: [
                          GestureDetector(
                            onTap: () {
                              print(
                                  'printing the booking model from controller as ${controller.bookingModel.value.toJson()} ');
                              print(
                                  "Publisher profile tapped and its data is ${controller.publisherUserModel.value.toJson()}");
                            },
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(60),
                              child: NetworkImageWidget(
                                imageUrl: controller
                                    .publisherUserModel.value.profilePic
                                    .toString(),
                                height: Responsive.width(14, context),
                                width: Responsive.width(14, context),
                              ),
                            ),
                          ),
                          Positioned(
                              bottom: 0,
                              right: 0,
                              child: SvgPicture.asset(
                                  "assets/icons/ic_verify.svg",
                                  height: 24,
                                  width: 24))
                        ],
                      ),
                      const SizedBox(
                        width: 10,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              controller.publisherUserModel.value
                                  .fullName()
                                  .toString(),
                              style: TextStyle(
                                  color: themeChange.getThem()
                                      ? AppThemeData.grey100
                                      : AppThemeData.grey800,
                                  fontFamily: AppThemeData.bold,
                                  fontSize: 16),
                            ),
                            Row(
                              children: [
                                Text(
                                  Constant.calculateReview(
                                      reviewCount: controller
                                          .publisherUserModel.value.reviewCount,
                                      reviewSum: controller
                                          .publisherUserModel.value.reviewSum),
                                  style: TextStyle(
                                      color: themeChange.getThem()
                                          ? AppThemeData.grey200
                                          : AppThemeData.grey700,
                                      fontFamily: AppThemeData.medium,
                                      fontSize: 14),
                                ),
                                const SizedBox(
                                  width: 5,
                                ),
                                Icon(
                                  Icons.star,
                                  size: 14,
                                  color: themeChange.getThem()
                                      ? AppThemeData.grey200
                                      : AppThemeData.grey700,
                                ),
                                const SizedBox(
                                  width: 5,
                                ),
                                Text(
                                  "•",
                                  style: TextStyle(
                                      color: themeChange.getThem()
                                          ? AppThemeData.grey500
                                          : AppThemeData.grey500,
                                      fontFamily: AppThemeData.medium,
                                      fontSize: 14),
                                ),
                                const SizedBox(
                                  width: 5,
                                ),
                                InkWell(
                                  onTap: () {
                                    Get.to(const RatingViewScreen(),
                                        arguments: {
                                          "receiverUserId": controller
                                              .publisherUserModel.value.id
                                        });
                                  },
                                  child: Text(
                                    "${double.parse(controller.publisherUserModel.value.reviewCount ?? "0").toStringAsFixed(0)} Ratings",
                                    style: TextStyle(
                                        decoration: TextDecoration.underline,
                                        decorationColor:
                                            AppThemeData.primary300,
                                        color: themeChange.getThem()
                                            ? AppThemeData.primary300
                                            : AppThemeData.primary300,
                                        fontFamily: AppThemeData.medium,
                                        fontSize: 14),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(
                        width: 5,
                      ),
                      InkWell(
                        onTap: () async {
                          await Constant.makePhoneCall(
                              "${controller.publisherUserModel.value.countryCode.toString()} ${controller.publisherUserModel.value.phoneNumber.toString()}");
                        },
                        child: SvgPicture.asset(
                          "assets/icons/ic_call.svg",
                        ),
                      ),
                      const SizedBox(
                        width: 10,
                      ),
                      InkWell(
                        onTap: () {
                          Get.to(const ChatScreen(), arguments: {
                            "receiverModel": controller.publisherUserModel.value
                          });
                        },
                        child: SvgPicture.asset(
                          "assets/icons/ic_chat.svg",
                        ),
                      )
                    ],
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    children: [
                      SvgPicture.asset(
                        "assets/icons/ic_car.svg",
                        colorFilter: ColorFilter.mode(
                            themeChange.getThem()
                                ? AppThemeData.grey300
                                : AppThemeData.grey600,
                            BlendMode.srcIn),
                      ),
                      const SizedBox(
                        width: 10,
                      ),
                      Text(
                        "${controller.bookingModel.value.vehicleInformation?.vehicleBrand?.name ?? ''} ${controller.bookingModel.value.vehicleInformation?.vehicleModel?.name ?? ''} (${controller.bookingModel.value.vehicleInformation?.licensePlatNumber ?? ''})",
                        style: TextStyle(
                          fontSize: 14,
                          color: themeChange.getThem()
                              ? AppThemeData.grey200
                              : AppThemeData.grey700,
                          fontFamily: AppThemeData.medium,
                        ),
                      ),
                    ],
                  ),
                ),
                controller.bookingModel.value.travelPreference == null
                    ? const SizedBox()
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 5),
                            child: Divider(),
                          ),
                          controller.bookingModel.value.travelPreference!
                                          .chattiness ==
                                      null ||
                                  controller.bookingModel.value
                                      .travelPreference!.chattiness!.isEmpty
                              ? const SizedBox()
                              : Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 5),
                                  child: Row(
                                    children: [
                                      controller
                                                  .bookingModel
                                                  .value
                                                  .travelPreference!
                                                  .chattiness ==
                                              "I’m the quite type"
                                          ? SvgPicture.asset(
                                              "assets/icons/ic_love_chat.svg")
                                          : SvgPicture.asset(
                                              "assets/icons/ic_quites.svg"),
                                      const SizedBox(
                                        width: 10,
                                      ),
                                      Expanded(
                                          child: Text(
                                        controller.bookingModel.value
                                            .travelPreference!.chattiness
                                            .toString(),
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: themeChange.getThem()
                                              ? AppThemeData.grey50
                                              : AppThemeData.grey900,
                                          fontFamily: AppThemeData.medium,
                                        ),
                                      )),
                                    ],
                                  ),
                                ),
                          controller.bookingModel.value.travelPreference!
                                          .smoking ==
                                      null ||
                                  controller.bookingModel.value
                                      .travelPreference!.smoking!.isEmpty
                              ? const SizedBox()
                              : Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 5),
                                  child: Row(
                                    children: [
                                      controller.bookingModel.value
                                                  .travelPreference!.smoking ==
                                              "No smoking, Please"
                                          ? SvgPicture.asset(
                                              "assets/icons/ic_no_smoking.svg")
                                          : SvgPicture.asset(
                                              "assets/icons/ic_smoking.svg"),
                                      const SizedBox(
                                        width: 10,
                                      ),
                                      Expanded(
                                          child: Text(
                                        controller.bookingModel.value
                                            .travelPreference!.smoking
                                            .toString(),
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: themeChange.getThem()
                                              ? AppThemeData.grey50
                                              : AppThemeData.grey900,
                                          fontFamily: AppThemeData.medium,
                                        ),
                                      )),
                                    ],
                                  ),
                                ),
                          controller.bookingModel.value.travelPreference!
                                          .music ==
                                      null ||
                                  controller.bookingModel.value
                                      .travelPreference!.music!.isEmpty
                              ? const SizedBox()
                              : Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 5),
                                  child: Row(
                                    children: [
                                      controller.bookingModel.value
                                                  .travelPreference!.music ==
                                              "Silence is golden"
                                          ? SvgPicture.asset(
                                              "assets/icons/ic_no_music.svg")
                                          : SvgPicture.asset(
                                              "assets/icons/ic_music.svg"),
                                      const SizedBox(
                                        width: 10,
                                      ),
                                      Expanded(
                                          child: Text(
                                        controller.bookingModel.value
                                            .travelPreference!.music
                                            .toString(),
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: themeChange.getThem()
                                              ? AppThemeData.grey50
                                              : AppThemeData.grey900,
                                          fontFamily: AppThemeData.medium,
                                        ),
                                      )),
                                    ],
                                  ),
                                ),
                          controller.bookingModel.value.travelPreference!
                                          .pets ==
                                      null ||
                                  controller.bookingModel.value
                                      .travelPreference!.pets!.isEmpty
                              ? const SizedBox()
                              : Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 5),
                                  child: Row(
                                    children: [
                                      SvgPicture.asset("assets/icons/pet.svg"),
                                      const SizedBox(
                                        width: 10,
                                      ),
                                      Expanded(
                                          child: Text(
                                        controller.bookingModel.value
                                            .travelPreference!.pets
                                            .toString(),
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: themeChange.getThem()
                                              ? AppThemeData.grey50
                                              : AppThemeData.grey900,
                                          fontFamily: AppThemeData.medium,
                                        ),
                                      )),
                                    ],
                                  ),
                                ),
                        ],
                      ),
                if (controller.bookingModel.value.vehicleInformation
                            ?.vehicleImages ==
                        null ||
                    controller.bookingModel.value.vehicleInformation!
                        .vehicleImages!.isEmpty)
                  const SizedBox()
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: SizedBox(
                      height: 100,
                      child: ListView.builder(
                        itemCount: controller.bookingModel.value
                            .vehicleInformation!.vehicleImages!.length,
                        shrinkWrap: true,
                        scrollDirection: Axis.horizontal,
                        itemBuilder: (context, index) {
                          return InkWell(
                            onTap: () {
                              Get.to(ImageViewScreen(
                                imageUrl: controller.bookingModel.value
                                    .vehicleInformation!.vehicleImages![index],
                              ));
                            },
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 5),
                              child: ClipRRect(
                                borderRadius:
                                    const BorderRadius.all(Radius.circular(10)),
                                child: NetworkImageWidget(
                                  imageUrl: controller
                                      .bookingModel
                                      .value
                                      .vehicleInformation!
                                      .vehicleImages![index],
                                  fit: BoxFit.cover,
                                  width: 100,
                                  height: 100.0,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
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
                  color: themeChange.getThem()
                      ? AppThemeData.grey700
                      : AppThemeData.grey200,
                  height: 6.0,
                ),
              ),
              const SizedBox(
                height: 10,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Payment Method".tr,
                            style: TextStyle(
                                color: themeChange.getThem()
                                    ? AppThemeData.grey300
                                    : AppThemeData.grey600,
                                fontFamily: AppThemeData.medium,
                                fontSize: 12),
                          ),
                          Text(
                            controller.paymentType.value.isNotEmpty
                                ? controller.paymentType.value
                                : "You’ll be charged after the ride",
                            style: TextStyle(
                                color: themeChange.getThem()
                                    ? AppThemeData.grey100
                                    : AppThemeData.grey800,
                                fontFamily: AppThemeData.medium,
                                fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                        onTap: () {
                          Get.to(const SelectPaymentMethodScreen(), arguments: {
                            "type": "bookingSelect",
                            "amount": ""
                          })!
                              .then(
                            (value) {
                              if (value != null) {
                                controller.paymentType.value =
                                    value['paymentType'];
                              }
                            },
                          );
                        },
                        child: const Icon(Icons.chevron_right_outlined))
                  ],
                ),
              ),
              const SizedBox(
                height: 10,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: RoundedButtonFill(
                  title: "Confirm Ride".tr,
                  color: AppThemeData.primary300,
                  textColor: AppThemeData.grey50,
                  onPress: () async {
                    int totalSeats = int.tryParse(controller
                            .bookingModel.value.totalSeat
                            .toString()) ??
                        0;
                    int bookedSeats = int.tryParse(controller
                            .bookingModel.value.bookedSeat
                            .toString()) ??
                        0;
                    int numberOfSheets =
                        controller.homeController.numberOfSheet.value;

                    if ((totalSeats - bookedSeats) < numberOfSheets) {
                      ShowToastDialog.showToast("Seats not available".tr);
                    } else if (controller.paymentType.value.isEmpty) {
                      ShowToastDialog.showToast(
                          "Please select payment method".tr);
                    } else {
                      bool isWoman =
                          controller.userModel.value.gender == "Ms./Mrs.";
                      if (isWoman &&
                          (controller.bookingModel.value.womenOnly == true)) {
                        controller.bookingPlace();
                      } else if (controller.bookingModel.value.womenOnly ==
                          false) {
                        controller.bookingPlace();
                      } else {
                        ShowToastDialog.showToast(
                            "This ride book only for woman");
                      }
                    }
                  },
                ),
              ),
              const SizedBox(
                height: 10,
              ),
            ],
          ));
    }); // End of Obx
  }

  // Helper to ensure controller is correctly disposed when the screen is popped
  // This is good practice to prevent memory leaks, especially with tagged controllers.
  // Although GetX tries to manage this, explicit disposal with a tag is safer.
  @override
  void dispose() {
    final Map<String, dynamic> arguments = Get.arguments ?? {};
    final BookingModel? bookingModel =
        arguments['bookingModel'] as BookingModel?;
    if (bookingModel?.id != null) {
      Get.delete<BookingDetailsController>(tag: bookingModel!.id);
      print(
          'BookingDetailsScreen: Disposed controller with tag: ${bookingModel.id}');
    }
  }
  
String _formatTimeOfDayString(String timeOfDayString) {
  if (timeOfDayString.startsWith('TimeOfDay(') &&
      timeOfDayString.endsWith(')')) {
    final String timePart = timeOfDayString.substring(
        'TimeOfDay('.length, timeOfDayString.length - 1);
    final List<String> parts = timePart.split(':');
    if (parts.length == 2) {
      final int? hour = int.tryParse(parts[0]);
      final int? minute = int.tryParse(parts[1]);

      if (hour != null && minute != null) {
        final DateTime dummyDate = DateTime(
            2000, 1, 1, hour, minute); // Use a dummy date for formatting
        return DateFormat.jm()
            .format(dummyDate); // Formats to "h:mm AM/PM" (e.g., 1:12 PM)
      }
    }
  }
  return timeOfDayString; // Return original if parsing fails
}

}
