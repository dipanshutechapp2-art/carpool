// add_your_ride_controller.dart
import 'dart:convert';
import 'dart:developer';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as google_map;
import 'package:poolmate/app/dashboard_screen.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/constant/show_toast_dialog.dart';
import 'package:poolmate/model/booking_model.dart';
import 'package:poolmate/model/map/city_list_model.dart';
import 'package:poolmate/model/map/direction_api_model.dart';
import 'package:poolmate/model/map/geometry.dart';
import 'package:poolmate/model/published_model.dart';
import 'package:poolmate/model/stop_over_model.dart';
import 'package:poolmate/model/user_model.dart';
import 'package:poolmate/model/vehicle_information_model.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:poolmate/utils/fire_store_utils.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

String mapAPIKey = "AIzaSyDqPIbaiGa0QfKFCaHTxMEixVroDmfUsq4"; // Your actual API key

class AddYourRideController extends GetxController {
  Rx<TextEditingController> pickUpLocationController = TextEditingController().obs;
  Rx<TextEditingController> dropLocationController = TextEditingController().obs;
  Rx<TextEditingController> selectedVehicleController = TextEditingController().obs;
  Rx<TextEditingController> dateController = TextEditingController().obs;

  RxInt luggageAllowed = 1.obs;
  RxInt numberOfSheet = 1.obs;
  RxBool womenOnly = false.obs;
  RxBool twoPassengerMaxInBack = false.obs;

  Rx<DateTime> selectedDate = DateTime.now().obs;

  Rx<CityModel> pickUpLocation = CityModel().obs;
  Rx<CityModel> dropLocation = CityModel().obs;
  Rx<UserModel> userModel = UserModel().obs;

  // Rx variables for recurring ride
  RxBool isRecurring = false.obs;
  RxMap<String, String> recurringDays = <String, String>{}.obs; // Stores day name and time string (e.g., {'Monday': 'TimeOfDay(09:00)'})
  RxInt recurringFrequency = 1.obs;

  RxBool isLoading = false.obs;

  @override
  void onInit() {
    getUserData();
    getVehicleInformation();
    super.onInit();
  }

  RxList<VehicleInformationModel> userVehicleList = <VehicleInformationModel>[].obs;
  Rx<VehicleInformationModel> selectedUserVehicle = VehicleInformationModel().obs;

  getVehicleInformation() async {
    await FireStoreUtils.getUserVehicleInformation().then((value) {
      
      if (value != null) {
        userVehicleList.value = value;
      }
    });
  }

  getUserData() async {
    await FireStoreUtils.getUserProfile(FireStoreUtils.getCurrentUid()).then((value) {
      if (value != null) {
        userModel.value = value;
      }
    });
  }

  var polylines = <google_map.Polyline>{}.obs;
  google_map.GoogleMapController? mapController;
  final RxList<Routes> routes = <Routes>[].obs;
  final RxInt selectedRouteIndex = (0).obs;

  void setMapController(google_map.GoogleMapController controller) {
    mapController = controller;
    fetchRoutes();
  }

  void fetchRoutes() async {
    final response = await http.get(Uri.parse(
        'https://maps.googleapis.com/maps/api/directions/json?origin=${pickUpLocation.value.geometry!.location!.lat},${pickUpLocation.value.geometry!.location!.lng}&destination=${dropLocation.value.geometry!.location!.lat},${dropLocation.value.geometry!.location!.lng}&alternatives=true&key=$mapAPIKey'));
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      DirectionAPIModel directionAPIModel = DirectionAPIModel.fromJson(data);
      routes.value = directionAPIModel.routes!;
      selectRoute(0);
    }
  }

  void selectRoute(int index) {
    var newPolylines = <google_map.Polyline>{};
    Routes route = routes[index];
    final overviewPolyline = route.overviewPolyline!.points;
    final polylineCoordinates = Constant.decodePolyline(overviewPolyline!);
    newPolylines.add(google_map.Polyline(
      polylineId: google_map.PolylineId('route_$index'),
      points: polylineCoordinates,
      color: Colors.blue,
      width: 5,
    ));
    polylines.value = newPolylines;
    selectedRouteIndex.value = index;
  }

  RxList<CityModel> cityList = <CityModel>[].obs;
  RxList<CityModel> selectedCityList = <CityModel>[].obs;
  RxList<CityModel> filterSelectedCityList = <CityModel>[].obs;
  RxList<CityModel> allSelectedCityList = <CityModel>[].obs;

  Future<String?> getPopularCity(double lat1, double lng1, double lat2, double lng2) async {
    final url = Uri.parse('https://maps.googleapis.com/maps/api/place/nearbysearch/json'
        '?location=${(lat1 + lat2) / 2},${(lng1 + lng2) / 2}&radius=50000&type=locality&key=$mapAPIKey');
    final response = await http.get(url);
    cityList.clear();
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      data['results'].forEach((v) {
        cityList.add(CityModel.fromJson(v));
      });
    } else {
      throw Exception('Failed to load cities');
    }
    return null;
  }

  final RxList<google_map.Polyline> wayPointPolyLines = <google_map.Polyline>[].obs;
  google_map.GoogleMapController? wayPointMapController;

  void setWayMapController(google_map.GoogleMapController controller) {
    wayPointMapController = controller;
  }

  RxInt distance = 0.obs;
  RxString estimatedTime = "".obs;
  RxList<StopOverModel> stopOverList = <StopOverModel>[].obs;

  wayPointFilter() async {
    allSelectedCityList.clear();
    filterSelectedCityList.clear();
    wayPointPolyLines.clear();
    stopOverList.clear();
    final waypointsString = selectedCityList.map((point) => '${point.geometry!.location!.lat},${point.geometry!.location!.lng}').join('|');
    final response = await http.get(Uri.parse(
        'https://maps.googleapis.com/maps/api/directions/json?origin=${pickUpLocation.value.geometry!.location!.lat},${pickUpLocation.value.geometry!.location!.lng}&destination=${dropLocation.value.geometry!.location!.lat},${dropLocation.value.geometry!.location!.lng}&alternatives=true&waypoints=optimize:true|$waypointsString&key=$mapAPIKey'));
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      DirectionAPIModel directionAPIModel = DirectionAPIModel.fromJson(data);
      Routes route = directionAPIModel.routes!.first;
      for (var element in route.legs!) {
        String price = (double.parse(Constant.distanceCalculate(element.distance!.value.toString())) * double.parse(selectedUserVehicle.value.vehicleType!.perKmCharges.toString())).toString();
        String recommendedPrice = (double.parse(Constant.distanceCalculate(element.distance!.value.toString())) * double.parse(selectedUserVehicle.value.vehicleType!.perKmCharges.toString())).toString();
        stopOverList.add(StopOverModel(
            duration: element.duration,
            distance: element.distance,
            endAddress: element.endAddress,
            endLocation: element.endLocation,
            price: price,
            recommendedPrice: recommendedPrice,
            startAddress: element.startAddress,
            startLocation: element.startLocation));
      }
      final overviewPolyline = route.overviewPolyline!.points;
      final polylineCoordinates = Constant.decodePolyline(overviewPolyline!);
      final polyline = google_map.Polyline(
        polylineId: const google_map.PolylineId("0"),
        color: AppThemeData.primary300,
        points: polylineCoordinates,
        width: 5,
      );
      wayPointPolyLines.add(polyline);
      for (int i = 0; i < selectedCityList.length; i++) {
        filterSelectedCityList.add(selectedCityList[directionAPIModel.routes!.first.waypointOrder![i]]);
      }
    }
    allSelectedCityList.add(pickUpLocation.value);
    allSelectedCityList.addAll(filterSelectedCityList);
    allSelectedCityList.add(dropLocation.value);
  }

  RxDouble price = 0.0.obs;
  RxDouble recommendedPrice = 0.0.obs;

  calculatePrice() {
    recommendedPrice.value = (double.parse(Constant.distanceCalculate(distance.value.toString())) * double.parse(selectedUserVehicle.value.vehicleType!.perKmCharges.toString()));
    price.value = (double.parse(Constant.distanceCalculate(distance.value.toString())) * double.parse(selectedUserVehicle.value.vehicleType!.perKmCharges.toString()));
  }

  changePriceVariant(bool isIncrement) {
    if (isIncrement) {
      price.value += 10.0;
    } else {
      price.value -= 10.0;
    }
  }

  changeStopOverPrice(int index, bool isIncrement) {
    StopOverModel stopOverModel = stopOverList[index];
    if (isIncrement) {
      stopOverModel.price = (double.parse((stopOverModel.price ?? '0.0').toString()) + 10.0).toString();
    } else {
      stopOverModel.price = (double.parse((stopOverModel.price ?? '0.0').toString()) - 10.0).toString();
    }
    stopOverList.removeAt(index);
    stopOverList.insert(index, stopOverModel);
    update();
  }

  Future<void> _publishSingleRide(DateTime departureDateTime) async {
    BookingModel bookingModel = BookingModel();
    bookingModel.id = Constant.getUuid();
    bookingModel.createdBy = FireStoreUtils.getCurrentUid();
    bookingModel.totalSeat = numberOfSheet.value.toString();
    bookingModel.pricePerSeat = price.value.toString();
    bookingModel.pickUpAddress = pickUpLocationController.value.text;
    bookingModel.dropAddress = dropLocationController.value.text;
    bookingModel.pickupLocation = pickUpLocation.value;
    bookingModel.dropLocation = dropLocation.value;
    bookingModel.stopOver = filterSelectedCityList;
    bookingModel.vehicleInformation = selectedUserVehicle.value;
    bookingModel.departureDateTime = Timestamp.fromDate(departureDateTime);
    bookingModel.distance = distance.value.toString();
    bookingModel.estimatedTime = estimatedTime.value;
    bookingModel.createdAt = Timestamp.now();
    bookingModel.twoPassengerMaxInBack = twoPassengerMaxInBack.value;
    bookingModel.womenOnly = womenOnly.value;
    bookingModel.luggageAllowed = luggageAllowed.value.toString();
    bookingModel.stopOverList = stopOverList;
    bookingModel.status = Constant.placed;
    bookingModel.travelPreference = userModel.value.travelPreference;
    bookingModel.driverVerify = userModel.value.isVerify;
    bookingModel.publish = true;
    bookingModel.isRecurringRide = false;
    bookingModel.recurringDaysTime = {};

    await FireStoreUtils.setBooking(bookingModel);
    await FireStoreUtils.setPublishedRide(BookingModel.fromJson(bookingModel.toJson()));
  }

  // Helper to convert day name to weekday integer (1=Monday, 7=Sunday)
  int _dayNameToWeekday(String dayName) {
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
// add_your_ride_controller.dart (Corrected Function)

  Future<void> _publishRecurringRidePattern() async {
    // === NEW: LOGIC TO CALCULATE THE NEXT DEPARTURE DATE ===
    DateTime now = DateTime.now();
    List<DateTime> upcomingDates = [];

    for (String dayName in recurringDays.keys) {
      String? timeString = recurringDays[dayName];
      if (timeString != null && timeString.isNotEmpty) {
        RegExp regExp = RegExp(r'TimeOfDay\((\d{2}):(\d{2})\)');
        Match? match = regExp.firstMatch(timeString);
        if (match != null) {
          int hour = int.parse(match.group(1)!);
          int minute = int.parse(match.group(2)!);
          TimeOfDay selectedTime = TimeOfDay(hour: hour, minute: minute);

          int targetWeekday = _dayNameToWeekday(dayName);
          if (targetWeekday == -1) continue;

          DateTime baseDate = DateTime(now.year, now.month, now.day);
          int daysToAdd = (targetWeekday - baseDate.weekday + 7) % 7;
          DateTime candidateDate = baseDate.add(Duration(days: daysToAdd));
          
          DateTime departureDateTime = DateTime(candidateDate.year, candidateDate.month, candidateDate.day, selectedTime.hour, selectedTime.minute);

          if (departureDateTime.isBefore(now)) {
            departureDateTime = departureDateTime.add(const Duration(days: 7));
          }
          upcomingDates.add(departureDateTime);
        }
      }
    }
    
    if(upcomingDates.isEmpty) {
        ShowToastDialog.showToast("Could not determine next ride date.".tr);
        return;
    }
    
    upcomingDates.sort((a, b) => a.compareTo(b));
    DateTime nextDepartureDate = upcomingDates.first;
    // === END OF CALCULATION LOGIC ===


    BookingModel ridePatternModel = BookingModel();
    ridePatternModel.id = Constant.getUuid();
    ridePatternModel.createdBy = FireStoreUtils.getCurrentUid();
    ridePatternModel.totalSeat = numberOfSheet.value.toString();
    ridePatternModel.pricePerSeat = price.value.toString();
    ridePatternModel.pickUpAddress = pickUpLocationController.value.text;
    ridePatternModel.dropAddress = dropLocationController.value.text;
    ridePatternModel.pickupLocation = pickUpLocation.value;
    ridePatternModel.dropLocation = dropLocation.value;
    ridePatternModel.stopOver = filterSelectedCityList;
    ridePatternModel.vehicleInformation = selectedUserVehicle.value;
    
    // === KEY CHANGES FOR RECURRING PATTERN ===
    // FIXED: Set a valid departure time for the next upcoming ride
    ridePatternModel.departureDateTime = Timestamp.fromDate(nextDepartureDate);
    ridePatternModel.isRecurringRide = true;
    ridePatternModel.recurringDaysTime = recurringDays.value;
    
    ridePatternModel.distance = distance.value.toString();
    ridePatternModel.estimatedTime = estimatedTime.value;
    ridePatternModel.createdAt = Timestamp.now();
    ridePatternModel.twoPassengerMaxInBack = twoPassengerMaxInBack.value;
    ridePatternModel.womenOnly = womenOnly.value;
    ridePatternModel.luggageAllowed = luggageAllowed.value.toString();
    ridePatternModel.stopOverList = stopOverList;
    ridePatternModel.status = Constant.placed;
    ridePatternModel.travelPreference = userModel.value.travelPreference;
    ridePatternModel.driverVerify = userModel.value.isVerify;
    ridePatternModel.publish = true;

    // <<< FIX: ADD THIS LINE BACK TO SAVE TO THE 'bookings' COLLECTION >>>
    await FireStoreUtils.setBooking(ridePatternModel);

    // This line correctly saves to the 'published_rides' collection
    await FireStoreUtils.setPublishedRide(ridePatternModel);
  }
  
  Future<void> publishRide() async {
    isLoading.value = true;
    ShowToastDialog.showLoader("Publishing Ride...".tr);

    try {
      if (isRecurring.value) {
        if (recurringDays.isEmpty) {
          ShowToastDialog.showToast("Please select at least one day for recurring ride".tr);
          return;
        }
        await _publishRecurringRidePattern();
      } else {
        await _publishSingleRide(selectedDate.value);
      }
      ShowToastDialog.showToast("Ride published successfully");
      Get.offAll(const DashBoardScreen());
    } catch (e) {
      log("Error during publishRide: $e");
      ShowToastDialog.showToast("An error occurred: $e".tr);
    } finally {
      isLoading.value = false;
      ShowToastDialog.closeLoader();
    }
  }

  // ... (rest of the file remains the same)
  var newPublishRideActive = <BookingModel>[].obs;
  var OldPublishRideActive = <BookingModel>[].obs;

  Future<List<BookingModel>> checkPublishRideBetweenIntervalTime() async {
    return await FireStoreUtils.checkAtivePublishes() ?? <BookingModel>[];
  }

  Future<Duration> getDuration({required Location startLocation, required Location endLocation}) async {
    final response = await http.get(Uri.parse(
        'https://maps.googleapis.com/maps/api/directions/json?origin=${startLocation.lat},${startLocation.lng}&destination=${endLocation.lat},${endLocation.lng}&alternatives=true&key=$mapAPIKey'));
    if (response.statusCode == 200) {
        final data = json.decode(response.body);
        DirectionAPIModel directionAPIModel = DirectionAPIModel.fromJson(data);
        if (directionAPIModel.routes != null && directionAPIModel.routes!.isNotEmpty) {
            Routes route = directionAPIModel.routes!.first;
            int? durationInSeconds = route.legs!.first.duration?.value;
            return Duration(seconds: durationInSeconds ?? 0);
        }
    }
    return Duration();
  }
}