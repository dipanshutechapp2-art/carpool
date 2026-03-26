import 'dart:convert';
import 'dart:developer';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart' as geocoding;
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import 'package:poolmate/app/home_screen/search_screen.dart';
import 'package:poolmate/constant/collection_name.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/constant/show_toast_dialog.dart';
import 'package:poolmate/model/booking_model.dart';
import 'package:poolmate/model/map/direction_api_model.dart';
import 'package:poolmate/model/map/geometry.dart';
import 'package:poolmate/model/prefredRouteModel.dart';
import 'package:poolmate/model/recent_search_model.dart';
import 'package:poolmate/model/stop_over_model.dart';
import 'package:poolmate/model/user_model.dart';
import 'package:poolmate/utils/fire_store_utils.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';


// Manages the state for the Find/Offer Pool toggle
enum PoolMode { find, offer }

class HomeController extends GetxController {
  Rx<TextEditingController> pickUpLocationController =
      TextEditingController().obs;
  Rx<TextEditingController> dropLocationController =
      TextEditingController().obs;
  Rx<TextEditingController> personController =
      TextEditingController(text: "1").obs;
  Rx<TextEditingController> dateController = TextEditingController().obs;

  // Holds the current state of the toggle (defaults to "Find Pool")
  var selectedPoolMode = PoolMode.find.obs;

  // Method to update the toggle state from the UI
  void changePoolMode(int index) {
    selectedPoolMode.value = PoolMode.values[index];
  }


  RxInt numberOfSheet = 1.obs;

  Rx<DateTime> selectedDate = DateTime.now().obs;

  Rx<Location> pickUpLocation = Location().obs;
  Rx<Location> dropLocation = Location().obs;

  RxList<RecentSearchModel> recentSearch = <RecentSearchModel>[].obs;

  RxBool isLoading = true.obs;
  Rx<UserModel> userModel = UserModel().obs;

  // NEW: Observable list for recurring ride requests
  RxList<RecentSearchModel> myRecurringRideRequests = <RecentSearchModel>[].obs;
  // NEW: Observable list for recurring ride offers
  RxList<BookingModel> myRecurringRideOffers = <BookingModel>[].obs;

  @override
  void onInit() {
    // TODO: implement onInit
    dateController.value.text =
        Constant.dateCustomizationShow(selectedDate.value).toString();
    getAdvertisement();
    getSearchHistory();
    addDepartureTime();
    super.onInit();
  }

  getSearchHistory() async {
    await FireStoreUtils.getSearchHistory().then((value) {
      if (value != null) {
        recentSearch.value = value;
      }
    });
    isLoading.value = false;
  }

// Add this method to your HomeController class
  Future<void> addToPreferredRoute(RecentSearchModel recentSearchModel) async {
    try {
      ShowToastDialog.showLoader("Adding to preferred routes");

      String docId = const Uuid().v4();
      PreferredRouteModel preferredRouteModel = PreferredRouteModel(
        id: docId,
        userId: FireStoreUtils.getCurrentUid(),
        pickUpAddress: recentSearchModel.pickUpAddress,
        dropAddress: recentSearchModel.dropAddress,
        pickUpLocation: recentSearchModel.pickUpLocation,
        dropLocation: recentSearchModel.dropLocation,
        createdAt: Timestamp.now(),
      );

      bool success =
          await FireStoreUtils.addToPreferredRoutes(preferredRouteModel);

      ShowToastDialog.closeLoader();

      if (success) {
        ShowToastDialog.showToast("Route added to preferred routes");
      } else {
        ShowToastDialog.showToast("Failed to add route to preferred routes");
      }
    } catch (e) {
      ShowToastDialog.closeLoader();
      ShowToastDialog.showToast("An error occurred: ${e.toString()}");
      print("Error adding to preferred routes: $e");
    }
  }

  RxList<BookingModel> searchedBookingList = <BookingModel>[].obs;

    // Previously provided searchRide() function
searchRide() async {
  ShowToastDialog.showLoader("Please wait");
  searchedBookingList.clear();

  if (pickUpLocation.value.lat != null) {
    List<geocoding.Placemark> placeMarks = await geocoding
        .placemarkFromCoordinates(
            pickUpLocation.value.lat!, pickUpLocation.value.lng!);
    Constant.country = placeMarks.first.country;
  }

  await FireStoreUtils().getTaxList().then((value) {
    if (value != null) {
      Constant.taxList = value;
    }
  });
  Timestamp startTime;
  if (Constant.dateCustomizationShow(selectedDate.value) == "Today") {
    startTime = Timestamp.fromDate(DateTime.now());
  } else {
    startTime = Timestamp.fromDate(DateTime(selectedDate.value.year,
        selectedDate.value.month, selectedDate.value.day, 0, 0, 0));
  }
  Timestamp endTime = Timestamp.fromDate(DateTime(selectedDate.value.year,
      selectedDate.value.month, selectedDate.value.day, 23, 59, 0));
  await FireStoreUtils.fireStore
      .collection(CollectionName.booking)
      .where('departureDateTime', isGreaterThanOrEqualTo: startTime)
      .where('departureDateTime', isLessThanOrEqualTo: endTime)
      .where('status', isEqualTo: Constant.placed)
      .where('publish', isEqualTo: true)
      // .where('createdBy', isNotEqualTo: FireStoreUtils.getCurrentUid())
      .get()
      .then((value) {
    for (var element in value.docs) {
      print("===> printing this search inside cont ${element.data()}");
      BookingModel bookingModel = BookingModel.fromJson(element.data());
      bool isPickupSame = pickupIsSame(bookingModel);

      if (isPickupSame) {
        searchedBookingList.add(bookingModel);
      }
    }
  });

  ShowToastDialog.closeLoader();
  Get.to(const SearchScreen())?.then((v) async {
    await getSearchHistory();
  });
}
  bool pickupIsSame(BookingModel bookingModel) {
    double radius = 10.0; // 10km radius
    bool isAnyNearby = false;

    // First check the main pickup and drop locations of the ride
    if (bookingModel.pickupLocation != null &&
        bookingModel.dropLocation != null) {
      double distanceToPickup = Constant.calculateDistance(
        Location(
            lat: bookingModel.pickupLocation!.geometry!.location!.lat,
            lng: bookingModel.pickupLocation!.geometry!.location!.lng),
        pickUpLocation.value,
      );

      double distanceToDrop = Constant.calculateDistance(
        Location(
            lat: bookingModel.dropLocation!.geometry!.location!.lat,
            lng: bookingModel.dropLocation!.geometry!.location!.lng),
        dropLocation.value,
      );

      // Debug prints to see the distances
      print('Distance to pickup: ${distanceToPickup.toStringAsFixed(2)} mile');
      print('Distance to drop: ${distanceToDrop.toStringAsFixed(2)} mile');
      print('Radius: $radius mile');

      // Check if both pickup and drop are within radius
      if (distanceToPickup <= radius && distanceToDrop <= radius) {
        isAnyNearby = true;
        print('Match found with main route!');
      }
    }

    // If no match with main route, check stopover list
    if (!isAnyNearby) {
      for (var element in bookingModel.stopOverList ?? []) {
        double distanceToPickup = Constant.calculateDistance(
          Location(
              lat: element.startLocation!.lat, lng: element.startLocation!.lng),
          pickUpLocation.value,
        );

        double distanceToDrop = Constant.calculateDistance(
          Location(
              lat: element.endLocation!.lat, lng: element.endLocation!.lng),
          dropLocation.value,
        );

        print(
            'Stopover - Distance to pickup: ${distanceToPickup.toStringAsFixed(2)} mile');
        print(
            'Stopover - Distance to drop: ${distanceToDrop.toStringAsFixed(2)} mile');

        // Check if both pickup and drop are within radius for stopover
        if (distanceToPickup <= radius && distanceToDrop <= radius) {
          isAnyNearby = true;
          print('Match found with stopover route!');
          break;
        }
      }
    }

    return isAnyNearby;
  }

  Future<StopOverModel?> getPrice(BookingModel bookingModel) async {
    // First, check if stopOverList exists and is not empty
    if (bookingModel.stopOverList == null ||
        bookingModel.stopOverList!.isEmpty) {
      // Log the issue
      print(
          "Error: bookingModel.stopOverList is null or empty for booking ${bookingModel.id}");
      return null; // Return null to indicate no price data available
    }

    try {
      StopOverModel stopOverModel = StopOverModel();
      List<Map<String, dynamic>> pickUpDistanceData = [];
      List<Map<String, dynamic>> dropUpDistanceData = [];

      // Process each element in stopOverList and add to distance data
      for (int i = 0; i < bookingModel.stopOverList!.length; i++) {
        var element = bookingModel.stopOverList![i];

        // Check for null locations
        if (element.startLocation == null || element.endLocation == null) {
          print(
              "Warning: Null location found in stopOver for booking ${bookingModel.id}");
          continue; // Skip this element
        }

        double distancePickup = Constant.calculateDistance(
            Location(
                lat: element.startLocation!.lat,
                lng: element.startLocation!.lng),
            pickUpLocation.value);
        double distanceDrop = Constant.calculateDistance(
            Location(
                lat: element.endLocation!.lat, lng: element.endLocation!.lng),
            dropLocation.value);

        print(
            "DistanceData :: pickUp :: ${element.startAddress} :: $distancePickup");
        print("DistanceData :: drop :: ${element.endAddress} :: $distanceDrop");

        pickUpDistanceData.add({
          'radius': distancePickup,
          'location': LatLng(element.startLocation?.lat ?? 0.0,
              element.startLocation?.lng ?? 0.0),
          'address': element.startAddress ?? '',
          'index': i
        });

        dropUpDistanceData.add({
          'radius': distanceDrop,
          'location': LatLng(
              element.endLocation?.lat ?? 0.0, element.endLocation?.lng ?? 0.0),
          'address': element.endAddress ?? '',
          'index': i
        });
      }

      // Check if our lists have data before sorting and accessing first element
      if (pickUpDistanceData.isEmpty || dropUpDistanceData.isEmpty) {
        print(
            "Error: No valid distance data could be calculated for booking ${bookingModel.id}");
        return null;
      }

      // Sort by distance to find closest points
      pickUpDistanceData.sort(
          (a, b) => (a['radius'] as double).compareTo(b['radius'] as double));
      dropUpDistanceData.sort(
          (a, b) => (a['radius'] as double).compareTo(b['radius'] as double));

      // Get the closest pickup and drop points
      var closestPickup = pickUpDistanceData.first;
      var closestDrop = dropUpDistanceData.first;

      // Set the stopOverModel with the closest locations and their addresses
      stopOverModel.startLocation = Northeast(
          lat: (closestPickup['location'] as LatLng).latitude,
          lng: (closestPickup['location'] as LatLng).longitude);
      stopOverModel.endLocation = Northeast(
          lat: (closestDrop['location'] as LatLng).latitude,
          lng: (closestDrop['location'] as LatLng).longitude);

      // Use the addresses from the closest pickup and drop points
      stopOverModel.startAddress = closestPickup['address'] as String;
      stopOverModel.endAddress = closestDrop['address'] as String;

      print("Selected pickup address: ${stopOverModel.startAddress}");
      print("Selected drop address: ${stopOverModel.endAddress}");

      return await getStopOverData(
          bookingModel: bookingModel, stopOverModel: stopOverModel);
    } catch (e, stackTrace) {
      print('stackTrace is $stackTrace');
      // Catch any errors that might occur
      print("Error in getPrice: $e");
      return null;
    }
  }

  setSearchHistory({String? serachHistoryId}) async {
    RecentSearchModel recentSearchModel = RecentSearchModel();
    recentSearchModel.pickUpAddress = pickUpLocationController.value.text;
    recentSearchModel.dropAddress = dropLocationController.value.text;
    recentSearchModel.pickUpLocation = pickUpLocation.value;
    recentSearchModel.dropLocation = dropLocation.value;
    recentSearchModel.person = personController.value.text;
    recentSearchModel.bookedDate = Timestamp.fromDate(selectedDate.value);
    recentSearchModel.userId = FireStoreUtils.getCurrentUid();
    recentSearchModel.createdAt = Timestamp.now();
    if (serachHistoryId != null) {
      recentSearchModel.id = serachHistoryId;
    } else {
      recentSearchModel.id = Constant.getUuid();
    }
    await FireStoreUtils.setSearchHistory(recentSearchModel);
  }

//set ride request data to search fields

 setRideRequestPost({
  String? serachHistoryId,
  required Timestamp? rideInstanceTimestamp,  // Changed parameter name and type
  required dynamic userOfferprice,
  required dynamic date,
  bool isRecurring = false,
  Map<String, String> recurringDays = const {},
}) async {
  RecentSearchModel recentSearchModel = RecentSearchModel();
  recentSearchModel.pickUpAddress = pickUpLocationController.value.text;
  recentSearchModel.dropAddress = dropLocationController.value.text;
  recentSearchModel.pickUpLocation = pickUpLocation.value;
  recentSearchModel.dropLocation = dropLocation.value;
  recentSearchModel.person = personController.value.text;

  if (isRecurring) {
    recentSearchModel.bookedDate = null;
  } else {
    try {
      recentSearchModel.bookedDate = Timestamp.fromDate(DateFormat('MMMM dd,yyyy').parse(date));
    } catch (e) {
      print("Error parsing date: $date in setRideRequestPost. Using current date. Error: $e");
      recentSearchModel.bookedDate = Timestamp.now();
    }
  }

  recentSearchModel.userId = FireStoreUtils.getCurrentUid();
  recentSearchModel.createdAt = Timestamp.now();

  recentSearchModel.isRecurring = isRecurring;
  recentSearchModel.recurringDays = recurringDays;

  // Assign the timestamp here
  recentSearchModel.requestedDateTime = rideInstanceTimestamp;
  recentSearchModel.userOfferedPrice = userOfferprice.toString();
  recentSearchModel.requestedDate = date; // This is the formatted date string (e.g., "July 15, 2025" or "Recurring")

  if (serachHistoryId != null) {
    recentSearchModel.id = serachHistoryId;
  } else {
    recentSearchModel.id = Constant.getUuid();
  }

  // --- Please provide the output of these lines after you run your app ---
  print("DEBUG (HomeController): RecentSearchModel before saving:");
  print("  id: ${recentSearchModel.id}");
  print("  requestedDateTime: ${recentSearchModel.requestedDateTime}");
  print("  bookedDate: ${recentSearchModel.bookedDate}");
  print("  isRecurring: ${recentSearchModel.isRecurring}");
  print("  recurringDays: ${recentSearchModel.recurringDays}");
  // ---------------------------------------------------------------------

  await FireStoreUtils.addRideRequestPost(recentSearchModel);
}

  setSearchDatatoFields(
      {required RecentSearchModel recentSearchModel,
      required DateTime? date}) async {
    print('pritning this recent serach as ${recentSearchModel.toJson()}');
    pickUpLocationController.value.text = recentSearchModel.pickUpAddress ?? '';
    dropLocationController.value.text = recentSearchModel.dropAddress ?? '';
    pickUpLocation.value =
        recentSearchModel.pickUpLocation ?? Location(lat: 0.0, lng: 0.0);
    dropLocation.value =
        recentSearchModel.dropLocation ?? Location(lat: 0.0, lng: 0.0);
    personController.value.text = recentSearchModel.person ?? '0';
    if (date != null) {
      selectedDate.value = date;
      dateController.value.text = Constant.dateCustomizationShow(date);
    } else {
      dateController.value.text = recentSearchModel.bookedDate != null
          ? Constant.dateCustomizationShow(
              recentSearchModel.bookedDate!.toDate())
          : Constant.dateCustomizationShow(DateTime.now());
    }
    setSearchHistory(serachHistoryId: recentSearchModel.id);
    await searchRide();
  }

  RxList<TimeSlot> departureTime = <TimeSlot>[].obs;
  RxList<TimeSlot> selectedDepartureTime = <TimeSlot>[].obs;
  RxBool verifyDriver = false.obs;
  RxBool isWoman = false.obs;

  Rx<RangeValues> currentRangeValues = const RangeValues(1, 10000).obs;
  Rx<TextEditingController> minPriceController =
      TextEditingController(text: "1").obs;
  Rx<TextEditingController> maxPriceController =
      TextEditingController(text: "10000").obs;

  addDepartureTime() {
    departureTime.add(TimeSlot(
        title: "Select All",
        start: DateTime(selectedDate.value.year, selectedDate.value.month,
            selectedDate.value.day, 0, 0, 0),
        end: DateTime(selectedDate.value.year, selectedDate.value.month,
            selectedDate.value.day, 23, 59, 0)));
    departureTime.add(TimeSlot(
        title: "Before 6:00 AM",
        start: DateTime(selectedDate.value.year, selectedDate.value.month,
            selectedDate.value.day, 0, 0, 0),
        end: DateTime(selectedDate.value.year, selectedDate.value.month,
            selectedDate.value.day, 06, 00, 0)));
    departureTime.add(TimeSlot(
        title: "06:00 AM - 12:00 noon",
        start: DateTime(selectedDate.value.year, selectedDate.value.month,
            selectedDate.value.day, 06, 00, 00),
        end: DateTime(selectedDate.value.year, selectedDate.value.month,
            selectedDate.value.day, 11, 59, 00)));
    departureTime.add(TimeSlot(
        title: "12:00 noon - 06:00 PM",
        start: DateTime(selectedDate.value.year, selectedDate.value.month,
            selectedDate.value.day, 12, 01, 00),
        end: DateTime(selectedDate.value.year, selectedDate.value.month,
            selectedDate.value.day, 18, 00, 00)));
    departureTime.add(TimeSlot(
        title: "after 06:00 PM",
        start: DateTime(selectedDate.value.year, selectedDate.value.month,
            selectedDate.value.day, 18, 00, 00),
        end: DateTime(selectedDate.value.year, selectedDate.value.month,
            selectedDate.value.day, 23, 59, 00)));
  }

  filterBookings({
    List<TimeSlot>? timeSlots,
    bool? verifyDrivers,
    bool? womenOnly,
    double? minPrice,
    double? maxPrice,
  }) async {
    print("===> ${searchedBookingList.length}");
    await searchRide();
    List<BookingModel> filterList = searchedBookingList.where((booking) {
      bool matches = true;

      // Filter by multiple time slots
      if (timeSlots != null && timeSlots.isNotEmpty) {
        bool withinTimeSlot = false;
        for (var slot in timeSlots) {
          if (booking.departureDateTime != null &&
              booking.departureDateTime!.toDate().isAfter(slot.start) &&
              booking.departureDateTime!.toDate().isBefore(slot.end)) {
            withinTimeSlot = true;
            break;
          }
        }
        if (!withinTimeSlot) {
          matches = false;
        }
      }

      // Verify drivers (assuming createdBy is not null or meets some criteria)
      if (verifyDrivers != null && verifyDrivers) {
        if (booking.driverVerify != true) {
          matches = false;
        }
      }

      // Filter by women only
      if (womenOnly != null && womenOnly) {
        if (booking.womenOnly != true) {
          matches = false;
        }
      }

      // Filter by price range
      if (minPrice != null || maxPrice != null) {
        double price = double.tryParse(booking.pricePerSeat ?? '0') ?? 0;
        if ((minPrice != null && price < minPrice) ||
            (maxPrice != null && price > maxPrice)) {
          matches = false;
        }
      }
      return matches;
    }).toList();
    searchedBookingList.value = filterList;
    Get.back();
  }

  RxList<String> bannerList = <String>[].obs;

  getAdvertisement() async {
    await FireStoreUtils.getUserProfile(FireStoreUtils.getCurrentUid())
        .then((value) {
      userModel.value = value!;
    });

    await FireStoreUtils.getAdvertiseBannersData().then((modelList) {
      bannerList.value = modelList;
    });
  }

  Future<StopOverModel?> getStopOverData({
    required BookingModel bookingModel,
    required StopOverModel stopOverModel,
  }) async {
    // Check if locations are available
    if (stopOverModel.startLocation == null ||
        stopOverModel.startLocation?.lat == null ||
        stopOverModel.startLocation?.lng == null ||
        stopOverModel.endLocation == null ||
        stopOverModel.endLocation?.lat == null ||
        stopOverModel.endLocation?.lng == null) {
      print("Error: Invalid locations for stopover");
      return null;
    }

    try {
      final uri = Uri.parse('https://maps.googleapis.com/maps/api/directions/json'
          '?origin=${stopOverModel.startLocation!.lat},${stopOverModel.startLocation!.lng}'
          '&destination=${stopOverModel.endLocation!.lat},${stopOverModel.endLocation!.lng}'
          '&alternatives=true'
         '&key=AIzaSyDqPIbaiGa0QfKFCaHTxMEixVroDmfUsq4'); // Using Constant for API Key

      print("==> Request: $uri");
      final response = await http.get(uri);
      print("==> Response status: ${response.statusCode}");

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        // Check if routes exist
        if (data['routes'] == null || (data['routes'] as List).isEmpty) {
          print("Error: No routes found in response");
          return null;
        }

        DirectionAPIModel directionAPIModel = DirectionAPIModel.fromJson(data);

        if (directionAPIModel.routes == null ||
            directionAPIModel.routes!.isEmpty) {
          print("Error: No routes in parsed model");
          return null;
        }

        Routes route = directionAPIModel.routes!.first;

        if (route.legs == null || route.legs!.isEmpty) {
          print("Error: No legs in route");
          return null;
        }

        // Get per mile charge with default value if not available
        final perKmCharge = double.tryParse(
                bookingModel.vehicleInformation?.vehicleType?.perKmCharges ??
                    '0') ??
            0.0;

        // Calculate distance and convert to appropriate format
        final distanceValue = route.legs![0].distance?.value?.toString() ?? '0';
        final calculatedDistance =
            double.tryParse(Constant.distanceCalculate(distanceValue)) ?? 0.0;

        // Calculate price (only once since they're identical)
        final calculatedPrice = (calculatedDistance * perKmCharge).toString();

        // Update stopover model
        stopOverModel.distance = route.legs!.first.distance;
        stopOverModel.duration = route.legs!.first.duration;
        stopOverModel.price = calculatedPrice;
        stopOverModel.recommendedPrice = calculatedPrice;

        return stopOverModel;
      } else {
        print(
            "Error: API request failed with status code ${response.statusCode}");
        return null;
      }
    } catch (e) {
      print("Exception during stopover API request: $e");
      return null;
    }
  }

  // NEW: Fetch all recurring ride requests for the current user
  Future<void> fetchMyRecurringRideRequests() async {
    try {
      List<RecentSearchModel> requests = await FireStoreUtils.getMyRecurringRideRequests();
      myRecurringRideRequests.assignAll(requests);
    } catch (e) {
      print('Error fetching my recurring ride requests: $e');
      // Handle error (e.g., show a toast)
    }
  }

  // NEW: Fetch all recurring ride offers for the current user
  Future<void> fetchMyRecurringRideOffers() async {
    try {
      List<BookingModel> offers = await FireStoreUtils.getMyRecurringRideOffers();
      myRecurringRideOffers.assignAll(offers);
    } catch (e) {
      print('Error fetching my recurring ride offers: $e');
      // Handle error (e.g., show a toast)
    }
  }

  // NEW: Delete a recurring ride request
  Future<bool> deleteMyRecurringRideRequest(String requestId) async {
    bool success = await FireStoreUtils.deleteRideRequest(requestId);
    if (success) {
      myRecurringRideRequests.removeWhere((element) => element.id == requestId);
      return true;
    }
    return false;
  }

  // NEW: Delete a recurring ride offer
  Future<bool> deleteMyRecurringRideOffer(String bookingId) async {
    BookingModel? bookingToDelete = myRecurringRideOffers.firstWhereOrNull((element) => element.id == bookingId);
    if (bookingToDelete == null) return false;

    bool success = await FireStoreUtils.deleteBooking(bookingToDelete) ?? false;
    if (success) {
      myRecurringRideOffers.removeWhere((element) => element.id == bookingId);
      return true;
    }
    return false;
  }

  // NEW: Update a recurring ride request
  Future<bool> updateMyRecurringRideRequest(RecentSearchModel updatedModel) async {
    bool success = await FireStoreUtils.updateRideRequest(updatedModel);
    if (success) {
      int index = myRecurringRideRequests.indexWhere((element) => element.id == updatedModel.id);
      if (index != -1) {
        myRecurringRideRequests[index] = updatedModel;
      }
      return true;
    }
    return false;
  }

  // NEW: Update a recurring ride offer
  Future<bool> updateMyRecurringRideOffer(BookingModel updatedModel) async {
    bool success = await FireStoreUtils.updateBooking(updatedModel);
    if (success) {
      int index = myRecurringRideOffers.indexWhere((element) => element.id == updatedModel.id);
      if (index != -1) {
        myRecurringRideOffers[index] = updatedModel;
      }
      return true;
    }
    return false;
  }

  @override
  void dispose() {
    // It's good practice to dispose controllers
    pickUpLocationController.value.dispose();
    dropLocationController.value.dispose();
    personController.value.dispose();
    dateController.value.dispose();
    minPriceController.value.dispose();
    maxPriceController.value.dispose();
    super.dispose();
  }
}

class TimeSlot {
  String title;
  DateTime start;
  DateTime end;

  TimeSlot({required this.title, required this.start, required this.end});
}

class LocationDistance {
  double radius;
  LatLng location;

  LocationDistance({required this.radius, required this.location});
}