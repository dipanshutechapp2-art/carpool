import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:poolmate/all_user_offeredModule/offered_bottom_sheet.dart';
import 'package:poolmate/app/home_screen/booking_details_screen.dart';
import 'package:poolmate/constant/collection_name.dart';
import 'package:poolmate/controller/home_controller.dart';
import 'package:poolmate/model/booking_model.dart';
import 'package:poolmate/model/map/place_picker_model.dart';
import 'package:poolmate/model/recent_search_model.dart';
import 'package:poolmate/model/stop_over_model.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:poolmate/utils/recuring_tab.dart';
import 'package:poolmate/widgets/google_map_search_place.dart';

// Imports added for new functionality
import 'dart:math'; // Added for distance calculation
import 'package:poolmate/utils/fire_store_utils.dart';
import 'package:poolmate/model/user_model.dart';
import 'package:poolmate/model/offer_ride_model.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/constant/send_notification.dart';

// Import for Theme Provider to match home_screen.dart
import 'package:provider/provider.dart';
import 'package:poolmate/utils/dark_theme_provider.dart';

// Helper function to calculate distance between two lat-lng points using Haversine formula
double calculateDistance(lat1, lon1, lat2, lon2) {
  var p = 0.017453292519943295; // Math.PI / 180
  var c = cos;
  var a = 0.5 -
      c((lat2 - lat1) * p) / 2 +
      c(lat1 * p) * c(lat2 * p) * (1 - c((lon2 - lon1) * p)) / 2;
  return 12742 * asin(sqrt(a)); // 2 * R; R = 6371 mile
}

class SearchHistoryScreen extends StatefulWidget {
  const SearchHistoryScreen({Key? key}) : super(key: key);

  @override
  State<SearchHistoryScreen> createState() => _SearchHistoryScreenState();
}

class _SearchHistoryScreenState extends State<SearchHistoryScreen>
    with SingleTickerProviderStateMixin {
  HomeController controller = Get.put(HomeController());
  final FirebaseFirestore fireStore = FirebaseFirestore.instance;
  List<RecentSearchModel> searchHistory = [];
  List<RecentSearchModel> filteredSearchHistory = [];
  List<BookingModel> publishList = [];
  List<BookingModel> filteredPublishList = [];
  bool isLoading = true;
  String? errorMessage;
  late TabController _tabController;
  List<RecentSearchModel> list = [];

  // State variable to track offered rides
  Set<String> offeredUserIds = {};

  // NEW: Cache for user profiles to avoid repeated fetches
  final Map<String, UserModel> _userCache = {};

  // NEW: Controller for the main search field
  final TextEditingController _searchController = TextEditingController();

  // Filter controllers - Fixed: Use dedicated controllers for filters
  final TextEditingController _fromFilterController = TextEditingController();
  final TextEditingController _toFilterController = TextEditingController();
  final TextEditingController _nearbyController = TextEditingController();
  final TextEditingController _dateFilterController = TextEditingController();

  double nearbyRadius = 10.0; // Default 10 mile radius

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    fetchSearchHistory();

    // Add listeners to all filter controllers
    _searchController
        .addListener(_applyFilters); // NEW: Listener for the main search bar
    _fromFilterController.addListener(_applyFilters);
    _toFilterController.addListener(_applyFilters);
    _nearbyController.addListener(_applyFilters);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose(); // NEW: Dispose the search controller
    _fromFilterController.dispose();
    _toFilterController.dispose();
    _nearbyController.dispose();
    _dateFilterController.dispose();

    super.dispose();
  }

  // MODIFIED: Apply all filters including the new search query to both lists
  void _applyFilters() {
    final searchQuery = _searchController.text.toLowerCase().trim();

    setState(() {
      // Filter Ride Takers (Search History)
      filteredSearchHistory = searchHistory.where((search) {
        final locationMatch = _matchesFilters(
            search.pickUpAddress, search.dropAddress, null, null);
        if (!locationMatch) return false;

        // NEW: Date filter
        final dateFilter = _dateFilterController.text.trim();
        if (dateFilter.isNotEmpty &&
            (search.requestedDate == null ||
                !search.requestedDate!
                    .toLowerCase()
                    .contains(dateFilter.toLowerCase()))) {
          return false;
        }

        if (searchQuery.isEmpty) return true;

        final user = _userCache[search.userId];
        final searchMatch =
            (search.pickUpAddress?.toLowerCase().contains(searchQuery) ??
                    false) ||
                (search.dropAddress?.toLowerCase().contains(searchQuery) ??
                    false) ||
                (user?.firstName?.toLowerCase().contains(searchQuery) ?? false);

        return searchMatch;
      }).toList();

      // Filter Ride Givers (Published Rides)
      filteredPublishList = publishList.where((ride) {
        final lat = ride.pickupLocation?.geometry?.location?.lat;
        final lng = ride.pickupLocation?.geometry?.location?.lng;
        final locationMatch =
            _matchesFilters(ride.pickUpAddress, ride.dropAddress, lat, lng);
        if (!locationMatch) return false;

        if (searchQuery.isEmpty) return true;

        final driver = _userCache[ride.createdBy];
        final searchMatch = (ride.pickUpAddress
                    ?.toLowerCase()
                    .contains(searchQuery) ??
                false) ||
            (ride.dropAddress?.toLowerCase().contains(searchQuery) ?? false) ||
            (driver?.firstName?.toLowerCase().contains(searchQuery) ?? false);

        return searchMatch;
      }).toList();
    });
  }

  bool _matchesFilters(
      String? pickupAddress, String? dropAddress, double? lat, double? lng) {
    final fromFilter = _fromFilterController.text.toLowerCase().trim();
    final toFilter = _toFilterController.text.toLowerCase().trim();
    final nearbyFilter = _nearbyController.text.toLowerCase().trim();

    if (fromFilter.isNotEmpty) {
      final matches = _locationContainsExactCity(pickupAddress, fromFilter);
      if (!matches) return false;
    }

    if (toFilter.isNotEmpty) {
      final matches = _locationContainsExactCity(dropAddress, toFilter);
      if (!matches) return false;
    }

    if (nearbyFilter.isNotEmpty && lat != null && lng != null) {
      final nearbyMatches =
          _locationContainsExactCity(pickupAddress, nearbyFilter) ||
              _locationContainsExactCity(dropAddress, nearbyFilter);
      if (!nearbyMatches) return false;
    }

    return true;
  }

  bool _locationContainsExactCity(String? address, String city) {
    if (address == null) return false;
    final lowerAddress = address.toLowerCase();
    final regex = RegExp(r'\b' + RegExp.escape(city.toLowerCase()) + r'\b');
    return regex.hasMatch(lowerAddress);
  }

  // MODIFIED: Clear all filters including the new search bar
  void _clearFilters() {
    _searchController.clear(); // NEW
    _fromFilterController.clear();
    _toFilterController.clear();
    _nearbyController.clear();
    _dateFilterController.clear();

    setState(() {
      filteredSearchHistory = List.from(searchHistory);
      filteredPublishList = List.from(publishList);
    });
  }

  // Show filter bottom sheet
  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        // THEME CHANGE: Get theme provider instance using the specified pattern
        final themeChange = Provider.of<DarkThemeProvider>(context);

        return Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          decoration: BoxDecoration(
            color: themeChange.getThem()
                ? AppThemeData.grey900
                : AppThemeData.grey50,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle bar
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Title
                Text(
                  'Filter Rides',
                  style: TextStyle(
                    fontSize: 18,
                    fontFamily: AppThemeData.semiBold,
                    color: themeChange.getThem()
                        ? AppThemeData.grey100
                        : AppThemeData.grey800,
                  ),
                ),
                const SizedBox(height: 20),
                InkWell(
                  onTap: () async {
                    DateTime? pickedDate = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime.now().subtract(Duration(days: 30)),
                      lastDate: DateTime.now().add(Duration(days: 365)),
                    );
                    if (pickedDate != null) {
                      String formattedDate =
                          DateFormat('MMMM dd,yyyy').format(pickedDate);
                      _dateFilterController.text = formattedDate;
                      _applyFilters();
                    }
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                          color: themeChange.getThem()
                              ? AppThemeData.grey700
                              : AppThemeData.grey200),
                      borderRadius: BorderRadius.circular(10),
                      color: themeChange.getThem()
                          ? AppThemeData.grey800
                          : AppThemeData.grey100,
                    ),
                    child: TextFormField(
                      controller: _dateFilterController,
                      enabled: false,
                      style: TextStyle(
                          color: themeChange.getThem()
                              ? AppThemeData.grey100
                              : AppThemeData.grey800,
                          fontFamily: AppThemeData.medium),
                      decoration: InputDecoration(
                        labelText: 'Filter by Date',
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 0),
                        prefixIcon: const Icon(Icons.calendar_today,
                            color: Colors.deepPurple),
                        labelStyle: TextStyle(
                            color: themeChange.getThem()
                                ? AppThemeData.grey200
                                : AppThemeData.grey700),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // From filter - Using InkWell with Google Places API
                InkWell(
                  onTap: () async {
                    Get.to(const GoogleMapSearchPlacesApi())!.then((value) {
                      if (value != null) {
                        PlaceDetailsModel placeDetailsModel = value;
                        _fromFilterController.text = placeDetailsModel
                            .result!.formattedAddress
                            .toString();
                        _applyFilters();
                      }
                    });
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                          color: themeChange.getThem()
                              ? AppThemeData.grey700
                              : AppThemeData.grey200),
                      borderRadius: BorderRadius.circular(10),
                      color: themeChange.getThem()
                          ? AppThemeData.grey800
                          : AppThemeData.grey100,
                    ),
                    child: TextFormField(
                      controller: _fromFilterController,
                      enabled: false,
                      style: TextStyle(
                          color: themeChange.getThem()
                              ? AppThemeData.grey100
                              : AppThemeData.grey800,
                          fontFamily: AppThemeData.medium),
                      decoration: InputDecoration(
                        labelText: 'From Location',
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 0),
                        prefixIcon:
                            const Icon(Icons.my_location, color: Colors.green),
                        labelStyle: TextStyle(
                            color: themeChange.getThem()
                                ? AppThemeData.grey200
                                : AppThemeData.grey700),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // To filter - Using InkWell with Google Places API
                InkWell(
                  onTap: () {
                    Get.to(const GoogleMapSearchPlacesApi())!.then((value) {
                      if (value != null) {
                        PlaceDetailsModel placeDetailsModel = value;
                        _toFilterController.text = placeDetailsModel
                            .result!.formattedAddress
                            .toString();
                        _applyFilters();
                      }
                    });
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                          color: themeChange.getThem()
                              ? AppThemeData.grey700
                              : AppThemeData.grey200),
                      borderRadius: BorderRadius.circular(10),
                      color: themeChange.getThem()
                          ? AppThemeData.grey800
                          : AppThemeData.grey100,
                    ),
                    child: TextFormField(
                      controller: _toFilterController,
                      enabled: false,
                      style: TextStyle(
                          color: themeChange.getThem()
                              ? AppThemeData.grey100
                              : AppThemeData.grey800,
                          fontFamily: AppThemeData.medium),
                      decoration: InputDecoration(
                        labelText: 'To Location',
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 0),
                        prefixIcon:
                            const Icon(Icons.location_on, color: Colors.red),
                        labelStyle: TextStyle(
                            color: themeChange.getThem()
                                ? AppThemeData.grey200
                                : AppThemeData.grey700),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Nearby filter - Using InkWell with Google Places API
                // InkWell(
                //   onTap: () {
                //     Get.to(const GoogleMapSearchPlacesApi())!.then((value) {
                //       if (value != null) {
                //         PlaceDetailsModel placeDetailsModel = value;
                //         _nearbyController.text = placeDetailsModel.result!.formattedAddress.toString();
                //         _applyFilters();
                //       }
                //     });
                //   },
                //   child: Container(
                //     decoration: BoxDecoration(
                //       border: Border.all(color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200),
                //       borderRadius: BorderRadius.circular(10),
                //        color: themeChange.getThem() ? AppThemeData.grey800 : AppThemeData.grey100,
                //     ),
                //     child: TextFormField(
                //       controller: _nearbyController,
                //       enabled: false,
                //       style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800, fontFamily: AppThemeData.medium),
                //       decoration: InputDecoration(
                //         labelText: 'Near Location',
                //         border: InputBorder.none,
                //         contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                //         prefixIcon: const Icon(Icons.near_me, color: Colors.blue),
                //         labelStyle: TextStyle(color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700),
                //       ),
                //     ),
                //   ),
                // ),

                const SizedBox(height: 16),

                // Nearby radius slider
                if (_nearbyController.text.isNotEmpty) ...[
                  Text(
                    'Nearby Radius: ${nearbyRadius.toInt()} mile',
                    style: TextStyle(
                        color: themeChange.getThem()
                            ? AppThemeData.grey100
                            : AppThemeData.grey800,
                        fontFamily: AppThemeData.medium),
                  ),
                  Slider(
                    value: nearbyRadius,
                    min: 1.0,
                    max: 50.0,
                    divisions: 49,
                    activeColor: AppThemeData.primary300,
                    onChanged: (value) {
                      setState(() {
                        nearbyRadius = value;
                      });
                      _applyFilters();
                    },
                  ),
                  const SizedBox(height: 16),
                ],

                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          _clearFilters();
                          Navigator.pop(context);
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          side: BorderSide(color: AppThemeData.primary300),
                        ),
                        child: Text('Clear All',
                            style: TextStyle(color: AppThemeData.primary300)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          _applyFilters();
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppThemeData.primary300,
                          foregroundColor: AppThemeData.grey50,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text('Apply Filters'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        );
      },
    );
  }

  // MODIFIED: Get active filters count including the search query
  int _getActiveFiltersCount() {
    int count = 0;
    if (_searchController.text.isNotEmpty) count++;
    if (_fromFilterController.text.isNotEmpty) count++;
    if (_toFilterController.text.isNotEmpty) count++;
    if (_nearbyController.text.isNotEmpty) count++;
    if (_dateFilterController.text.isNotEmpty) count++; // NEW
    return count;
  }

  // MODIFIED: Function now also fetches user data for ride givers and takers, and filters published rides.
  Future<void> fetchSearchHistory() async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      // Clear existing data
      list.clear();
      publishList.clear();

      // Get current date at start of day for comparison for ride requests
      DateTime now = DateTime.now();
      DateTime startOfToday = DateTime(now.year, now.month, now.day);
      Timestamp todayTimestamp = Timestamp.fromDate(startOfToday);
      
      // NEW: Get current time for filtering published rides to only show future/current rides
      Timestamp nowTimestamp = Timestamp.fromDate(now); 

      // Get all search history (ride requests) - Filtered for today
      await fireStore
          .collection(CollectionName.all_ride_request)
          .where('createdAt', isGreaterThanOrEqualTo: todayTimestamp)
          .orderBy('createdAt', descending: true)
          .get()
          .then((querySnapshot) {
        for (var doc in querySnapshot.docs) {
          try {
            RecentSearchModel searchModel =
                RecentSearchModel.fromJson(doc.data());
            list.add(searchModel);
          } catch (e) {
            print('Error parsing document ${doc.id}: $e');
          }
        }
      });

      // Get published rides - FILTERED FOR FUTURE DEPARTURE TIME
      await fireStore
          .collection(CollectionName.publishedRides)
          // ADDED FILTER: Only fetch rides departing now or in the future
          .where('departureDateTime', isGreaterThanOrEqualTo: nowTimestamp)
          // Add orderBy for consistency and to use the filter efficiently
          .orderBy('departureDateTime', descending: true)
          .get()
          .then((querySnapshot) {
        print(
            'Number of published rides documents fetched: ${querySnapshot.docs.length}'); 
        for (var doc in querySnapshot.docs) {
          print('Processing document: ${doc.id}');
          print(
              'Document data: ${doc.data()}'); 
          try {
            BookingModel publishedRide = BookingModel.fromJson(doc.data());
            // Client-side filter fallback (though Firestore query should handle it)
            if (publishedRide.departureDateTime == null || publishedRide.departureDateTime!.toDate().isAfter(now)) {
                publishList.add(publishedRide);
            }
          } catch (e) {
            print(
                'Error parsing document ${doc.id}: $e');
          }
        }
      });

      // NEW: Batch fetch user data for caching
      Set<String> userIds = {};
      for (var request in list) {
        if (request.userId != null && request.userId!.isNotEmpty) {
          userIds.add(request.userId!);
        }
      }
      for (var ride in publishList) {
        if (ride.createdBy != null && ride.createdBy!.isNotEmpty) {
          userIds.add(ride.createdBy!);
        }
      }

      for (String userId in userIds) {
        if (!_userCache.containsKey(userId)) {
          UserModel? user = await FireStoreUtils.getUserProfile(userId);
          if (user != null) {
            _userCache[userId] = user;
          }
        }
      }

      setState(() {
        searchHistory = list;
        // publishList is already populated
        isLoading = false;
      });

      // Apply any existing filters upon fetching
      _applyFilters();
    } catch (error) {
      print('Error fetching search history: $error');
      setState(() {
        errorMessage = 'Failed to load search history';
        isLoading = false;
      });
    }
  }

  String formatTimestamp(Timestamp? timestamp) {
    if (timestamp == null) return 'N/A';
    try {
      DateTime dateTime = timestamp.toDate();
      return DateFormat('MMM dd,yyyy • hh:mm a').format(dateTime);
    } catch (e) {
      return 'Invalid date';
    }
  }

  String formatBookedDate(Timestamp? timestamp) {
    if (timestamp == null) return 'N/A';
    try {
      DateTime dateTime = timestamp.toDate();
      return DateFormat('MMM dd,yyyy').format(dateTime);
    } catch (e) {
      return 'Invalid date';
    }
  }

  // NEW: Method to send ride offer, adapted from find_rider.dart
  Future<void> _sendRideOffer(
      BookingModel driverRide, RecentSearchModel passengerRequest) async {
    final passengerUserId = passengerRequest.userId;
    if (passengerUserId == null || passengerUserId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("Cannot send offer: Passenger ID is missing.")));
      return;
    }

    try {
      UserModel? passengerUser =
          await FireStoreUtils.getUserProfile(passengerUserId);
      if (passengerUser == null) {
        throw Exception("Passenger user profile not found.");
      }

      // Determine the price to offer:
      // If the passenger has offered a price, use that.
      // Otherwise, default to the driver's pricePerSeat.
      String? priceToOffer = passengerRequest.userOfferedPrice;
      if (priceToOffer == null || priceToOffer.isEmpty) {
        priceToOffer = driverRide.pricePerSeat;
      }

      OfferedRideModel offeredRideModel = OfferedRideModel(
        // driverId should be the ID of the logged-in driver offering the ride
        // Assuming FireStoreUtils.getCurrentUid() gives the current driver's ID
        driverId: FireStoreUtils
            .getCurrentUid(), // Corrected this based on typical driver-offer flow
        userId:
            passengerUserId, // The ID of the user receiving the offer (the passenger)
        rideId: driverRide.id, // The ID of the driver's published ride
        userName: passengerUser.firstName,
        userProfilePic: passengerUser.profilePic,
        pickUpAddress: driverRide.pickUpAddress,
        dropAddress: driverRide.dropAddress,
        // Use the calculated priceToOffer for the 'price' field
        price: priceToOffer, // <--- MODIFIED THIS LINE
        distance: driverRide.distance,
        pickupLocation: driverRide.pickupLocation,
        dropLocation: driverRide.dropLocation,
        status: "pending",
        createdAt: Timestamp.now(),
        totalSeat: driverRide.totalSeat,
        bookedSeat: driverRide.bookedSeat,
        estimatedTime: driverRide.estimatedTime,
        pricePerSeat: driverRide
            .pricePerSeat, // Keep driver's original price here if needed for reference
        luggageAllowed: driverRide.luggageAllowed,
        bookedUserId: driverRide.bookedUserId,
        cancelledUserId: driverRide.cancelledUserId,
        stopOver: driverRide.stopOver,
        stopOverList: driverRide.stopOverList,
        vehicleInformation: driverRide.vehicleInformation,
        travelPreference: driverRide.travelPreference,
        departureDateTime: driverRide.departureDateTime,
        womenOnly: driverRide.womenOnly,
        driverVerify: driverRide.driverVerify,
        twoPassengerMaxInBack: driverRide.twoPassengerMaxInBack,
        publish: driverRide.publish,
        driverLocation: driverRide.driverLocation,
        isDriverLocationSharing: driverRide.isDriverLocationSharing,
        userOfferedPrice: passengerRequest
            .userOfferedPrice, // Still include this for historical record if desired
      );

      String? offeredRideId =
          await FireStoreUtils.createOfferedRide(offeredRideModel);

      if (offeredRideId != null) {
        await SendNotification.sendOneNotification(
          token: passengerUser.fcmToken.toString(),
          type: Constant.ride_offered,
          payload: {
            'offeredRideId': offeredRideId,
            'type': Constant.ride_offered,
          },
        );

        setState(() {
          offeredUserIds.add(passengerUserId);
        });

        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Ride offer sent successfully!")));
      }
    } catch (e) {
      print("Error sending ride offer: $e");
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to send ride offer: $e")));
    }
  }

  // MODIFIED: Method to show the bottom sheet for offering a ride, which now handles the full offer logic.
// MODIFIED: Method to show the bottom sheet for offering a ride, now with pending offer check.
  void _showOfferRideBottomSheet(RecentSearchModel passengerRequest) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return OfferRideBottomSheet(
          passengerRequest: passengerRequest,
          onOfferRide: (driverRide) async {
            // Show a loading indicator while we perform checks and send the offer.
            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (BuildContext context) {
                return const Center(child: CircularProgressIndicator());
              },
            );

            try {
              final totalSeats = int.tryParse(driverRide.totalSeat ?? '0') ?? 0;
              final bookedSeats =
                  int.tryParse(driverRide.bookedSeat ?? '0') ?? 0;

              // *** NEW: QUERY FOR PENDING OFFERS FOR THIS RIDE ***
              // NOTE: Replace 'offeredRides' with the actual name of your Firestore collection for offers.
              final pendingOffersSnapshot = await fireStore
                  .collection(
                      'offeredRides') // This collection name is an assumption.
                  .where('rideId', isEqualTo: driverRide.id)
                  .where('status', isEqualTo: 'pending')
                  .get();

              final pendingOffersCount = pendingOffersSnapshot.docs.length;

              // *** MODIFIED CHECK: Include pending offers in the calculation ***
              if ((bookedSeats + pendingOffersCount) >= totalSeats) {
                Navigator.pop(context); // Close the loading dialog
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text(
                      "Cannot offer ride: All seats are either booked or have pending offers."),
                  backgroundColor: Colors.orange,
                ));
                return; // Stop the function
              }

              // If the check passes, proceed with sending the actual offer.
              await _sendRideOffer(driverRide, passengerRequest);

              // Update the passenger request in Firestore to mark as offered
              if (passengerRequest.id != null) {
                await fireStore
                    .collection(CollectionName.all_ride_request)
                    .doc(passengerRequest.id)
                    .update({'hasOffered': true});

                // Update the local state for immediate UI change
                if (mounted) {
                  setState(() {
                    passengerRequest.hasOffered = true;
                  });
                }
              }

              // Close the loading dialog on success
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              }
            } catch (e) {
              // Close the loading dialog on error
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              }
              print("Error during ride offer process: $e");
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Failed to send offer: $e")));
              }
            }
          },
        );
      },
    );
  }

  // NEW: Method to show the Ride Request Details Bottom Sheet
  void _showRideRequestDetailsBottomSheet(RecentSearchModel passengerRequest) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor:
          Colors.transparent, // Make it transparent to allow custom shape
      builder: (context) {
        return RideRequestDetailsBottomSheet(
            passengerRequest: passengerRequest,
            userModel: _userCache[
                passengerRequest.userId] // Pass the cached user model
            );
      },
    );
  }

  Widget _buildCardLayout({required List<Widget> children}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth > 600) {
          // Tablet layout
          return GridView.count(
            crossAxisCount: 2,
            childAspectRatio: 3 / 2,
            children: children,
          );
        } else {
          // Mobile layout
          return ListView(
            children: children,
          );
        }
      },
    );
  }
Widget _buildRideTakersTab(
  BuildContext context,
  bool isLoading,
  String? errorMessage,
  List<RecentSearchModel> filteredSearchHistory,
  int activeFiltersCount,
  Function() clearFilters,
  Function() fetchSearchHistory,
  Map<String, UserModel> userCache,
  Function(RecentSearchModel) showOfferRideBottomSheet,
  Function(RecentSearchModel) showRideRequestDetailsBottomSheet,
) {
  final themeChange = Provider.of<DarkThemeProvider>(context);
  if (isLoading) {
    return const Center(child: CircularProgressIndicator());
  }

  if (errorMessage != null) {
    return Center(child: Text(errorMessage));
  }

  if (filteredSearchHistory.isEmpty) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history, size: 64, color: Colors.grey),
          SizedBox(height: 16),
          Text(
            activeFiltersCount > 0
                ? 'No ride requests match your filters'
                : 'No ride requests found',
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
          if (activeFiltersCount > 0) ...[
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: clearFilters,
              child: const Text('Clear Filters'),
            ),
          ],
        ],
      ),
    );
  }

  return RefreshIndicator(
    onRefresh: () => fetchSearchHistory(),
    child: ListView.builder(
      itemCount: filteredSearchHistory.length,
      itemBuilder: (context, index) {
        final search = filteredSearchHistory[index];
        final bool isOffered = search.hasOffered == true;
        final user = userCache[search.userId];

        return InkWell(
          onTap: () => showRideRequestDetailsBottomSheet(search),
          child: Card(
            color: themeChange.getThem()
                ? AppThemeData.grey900
                : AppThemeData.grey50,
            margin: const EdgeInsets.all(8),
            elevation: 2,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                    color: themeChange.getThem()
                        ? AppThemeData.grey700
                        : AppThemeData.grey200)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (user != null) ...[
                    Row(
                      children: [
                        Icon(Icons.person_pin,
                            color: themeChange.getThem()
                                ? AppThemeData.grey100
                                : AppThemeData.grey800,
                            size: 20),
                        const SizedBox(width: 8),
                        Text(
                          user.firstName ?? 'A Poolmate User',
                          style: TextStyle(
                              fontFamily: AppThemeData.semiBold,
                              color: themeChange.getThem()
                                  ? AppThemeData.grey100
                                  : AppThemeData.grey800),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Divider(
                        height: 1,
                        color: themeChange.getThem()
                            ? AppThemeData.grey700
                            : AppThemeData.grey200),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          search.pickUpAddress ??
                              'Pickup location not specified',
                          style: TextStyle(
                              fontSize: 14,
                              color: themeChange.getThem()
                                  ? AppThemeData.grey100
                                  : AppThemeData.grey800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const SizedBox(width: 3),
                      Container(
                        width: 1,
                        height: 20,
                        color: themeChange.getThem()
                            ? AppThemeData.grey600
                            : AppThemeData.grey300,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          search.dropAddress ?? 'Drop location not specified',
                          style: TextStyle(
                              fontSize: 14,
                              color: themeChange.getThem()
                                  ? AppThemeData.grey100
                                  : AppThemeData.grey800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Divider(
                      height: 1,
                      color: themeChange.getThem()
                          ? AppThemeData.grey700
                          : AppThemeData.grey200),
                  const SizedBox(height: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (search.userOfferedPrice != null &&
                              search.userOfferedPrice!.isNotEmpty)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Offered Price',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '\$${search.userOfferedPrice!}',
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontFamily: AppThemeData.semiBold,
                                      color: themeChange.getThem()
                                          ? AppThemeData.grey100
                                          : AppThemeData.grey800),
                                ),
                              ],
                            ),
                          if (search.userOfferedPrice == null ||
                              search.userOfferedPrice!.isEmpty)
                            const Spacer(),
                          ElevatedButton.icon(
                            onPressed: isOffered
                                ? null
                                : () => showOfferRideBottomSheet(search),
                            icon: Icon(
                              isOffered ? Icons.check : Icons.directions_car,
                              size: 16,
                              color: AppThemeData.grey50,
                            ),
                            label: Text(isOffered ? "Offered" : "Offer Ride"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isOffered
                                  ? Colors.grey
                                  : AppThemeData.primary300,
                              foregroundColor: AppThemeData.grey50,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (search.isRecurringRide == true &&
                          search.recurringDays != null &&
                          search.recurringDays!.isNotEmpty)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Weekly Schedule",
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 8),
                            WeekdayIndicator(
                              activeDays: search.recurringDays!,
                              themeChange: themeChange,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(Icons.access_time,
                                    size: 14, color: Colors.grey),
                                const SizedBox(width: 4),
                                Text(
                                  'at ${_formatTimeOfDayString(search.recurringDays!.values.first,)}',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: themeChange.getThem()
                                          ? AppThemeData.grey200
                                          : AppThemeData.grey700),
                                ),
                              ],
                            ),
                          ],
                        )
                      else if (search.requestedDate != null)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Requested On',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${search.requestedDate ?? ""} at ${search.requestedDateTime != null ? DateFormat.jm().format(search.requestedDateTime!.toDate()) : ""}',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: themeChange.getThem()
                                      ? AppThemeData.grey200
                                      : AppThemeData.grey700),
                            ),
                          ],
                        )
                    ],
                  )
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

Widget _buildRideGiversTab(
  BuildContext context,
  bool isLoading,
  String? errorMessage,
  List<BookingModel> filteredPublishList,
  int activeFiltersCount,
  Function() clearFilters,
  Function() fetchSearchHistory,
  Map<String, UserModel> userCache,
  HomeController controller,
) {
  final themeChange = Provider.of<DarkThemeProvider>(context);
  if (isLoading) {
    return const Center(child: CircularProgressIndicator());
  }

  if (errorMessage != null) {
    return Center(child: Text(errorMessage));
  }

  if (filteredPublishList.isEmpty) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.drive_eta, size: 64, color: Colors.grey),
          SizedBox(height: 16),
          Text(
            activeFiltersCount > 0
                ? 'No ride offers match your filters'
                : 'No ride offers found',
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
          if (activeFiltersCount > 0) ...[
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: clearFilters,
              child: const Text('Clear Filters'),
            ),
          ],
        ],
      ),
    );
  }

  // Sort the list by departureDateTime in ASCENDING order for upcoming rides
  filteredPublishList.sort((a, b) {
    final aDate = a.departureDateTime?.toDate() ?? DateTime(0);
    final bDate = b.departureDateTime?.toDate() ?? DateTime(0);
    return aDate.compareTo(bDate); // ASCENDING order for closest upcoming ride
  });

  return RefreshIndicator(
    onRefresh: () => fetchSearchHistory(),
    child: ListView.builder(
      itemCount: filteredPublishList.length,
      itemBuilder: (context, index) {
        final ride = filteredPublishList[index];
        final driver = userCache[ride.createdBy];

        return GestureDetector(
          onTap: () async {
            // Your existing onTap logic for navigating to BookingDetailsScreen
            StopOverModel? stopOverModel = await controller.getPrice(ride);
            Get.to(() => const BookingDetailsScreen(), arguments: {
              "bookingModel": ride,
              "stopOverModel": stopOverModel,
              "pickUpLocation": controller.pickUpLocation.value,
              "dropLocation": controller.dropLocation.value,
              'isFromallUserSearch': true,
            });
          },
          child: Card(
            color: themeChange.getThem()
                ? AppThemeData.grey900
                : AppThemeData.grey50,
            margin: const EdgeInsets.all(8),
            elevation: 2,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                    color: themeChange.getThem()
                        ? AppThemeData.grey700
                        : AppThemeData.grey200)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (driver != null) ...[
                    Row(
                      children: [
                        Icon(Icons.person_pin,
                            color: themeChange.getThem()
                                ? AppThemeData.grey100
                                : AppThemeData.grey800,
                            size: 20),
                        const SizedBox(width: 8),
                        Text(
                          driver.firstName ?? 'User',
                          style: TextStyle(
                              fontFamily: AppThemeData.semiBold,
                              color: themeChange.getThem()
                                  ? AppThemeData.grey100
                                  : AppThemeData.grey800),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Divider(
                        height: 1,
                        color: themeChange.getThem()
                            ? AppThemeData.grey700
                            : AppThemeData.grey200),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          ride.pickUpAddress ?? 'Pickup location not specified',
                          style: TextStyle(
                              fontSize: 14,
                              color: themeChange.getThem()
                                  ? AppThemeData.grey100
                                  : AppThemeData.grey800),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const SizedBox(width: 3),
                      Container(
                        width: 1,
                        height: 20,
                        color: themeChange.getThem()
                            ? AppThemeData.grey600
                            : AppThemeData.grey300,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          ride.dropAddress ?? 'Drop location not specified',
                          style: TextStyle(
                              fontSize: 14,
                              color: themeChange.getThem()
                                  ? AppThemeData.grey100
                                  : AppThemeData.grey800),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green[100],
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '\$${ride.pricePerSeat ?? '0'}/seat',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.green[800],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.blue[100],
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.person,
                                size: 12, color: Colors.blue[800]),
                            const SizedBox(width: 2),
                            Text(
                              '${(int.tryParse(ride.totalSeat ?? '0') ?? 0) - (int.tryParse(ride.bookedSeat ?? '0') ?? 0)} seats',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.blue[800],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Divider(
                      height: 1,
                      color: themeChange.getThem()
                          ? AppThemeData.grey700
                          : AppThemeData.grey200),
                  const SizedBox(height: 12),
                  if (ride.isRecurringRide == true &&
                      ride.recurringDaysTime != null &&
                      ride.recurringDaysTime!.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Weekly Schedule",
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 8),
                        WeekdayIndicator(
                          activeDays: ride.recurringDaysTime!,
                          themeChange: themeChange,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.access_time,
                                size: 14, color: Colors.grey),
                            const SizedBox(width: 4),
                            Text(
                              'at ${_formatTimeOfDayString(ride.recurringDaysTime!.values.first,)}',
                              style: TextStyle(
                                  fontSize: 12,
                                  color: themeChange.getThem()
                                      ? AppThemeData.grey200
                                      : AppThemeData.grey700),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: _getStatusColor(ride.status),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                ride.status?.toUpperCase() ?? 'UNKNOWN',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            if (ride.createdAt != null)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  const Text(
                                    'Published on',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  Text(
                                    DateFormat('MMM dd, yyyy')
                                        .format(ride.createdAt!.toDate()),
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: themeChange.getThem()
                                            ? AppThemeData.grey200
                                            : AppThemeData.grey700),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ],
                    )
                  else
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _getStatusColor(ride.status),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            ride.status?.toUpperCase() ?? 'UNKNOWN',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        if (ride.departureDateTime != null)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text(
                                'Departure',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                ),
                              ),
                              Text(
                                formatTimestamp(ride.departureDateTime),
                                style: TextStyle(
                                    fontSize: 12,
                                    color: themeChange.getThem()
                                        ? AppThemeData.grey200
                                        : AppThemeData.grey700),
                              ),
                            ],
                          ),
                      ],
                    ),
                  if (ride.womenOnly == true ||
                      ride.luggageAllowed != null ||
                      ride.twoPassengerMaxInBack == true)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          if (ride.womenOnly == true)
                            _buildFeatureChip(
                                'Women Only', Icons.woman, Colors.pink),
                          if (ride.luggageAllowed != null &&
                              ride.luggageAllowed != '0')
                            _buildFeatureChip(
                                'Luggage OK', Icons.luggage, Colors.orange),
                          if (ride.twoPassengerMaxInBack == true)
                            _buildFeatureChip('Max 2 Back',
                                Icons.airline_seat_recline_normal, Colors.purple),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
  // Helper method to get status color
  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'placed':
        return Colors.blue;
      case 'active':
        return Colors.green;
      case 'completed':
        return Colors.grey;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  // Helper method to build feature chips
  Widget _buildFeatureChip(String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 10,
            color: color,
          ),
          const SizedBox(width: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // Build active filters display
  Widget _buildActiveFilters() {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    final activeFilters = <String>[];
    if (_fromFilterController.text.isNotEmpty) {
      activeFilters.add('From: ${_fromFilterController.text}');
    }
    if (_toFilterController.text.isNotEmpty) {
      activeFilters.add('To: ${_toFilterController.text}');
    }
    if (_nearbyController.text.isNotEmpty) {
      activeFilters.add('Near: ${_nearbyController.text}');
    }
    if (_dateFilterController.text.isNotEmpty) {
      activeFilters.add('Date: ${_dateFilterController.text}');
    }

    if (activeFilters.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppThemeData.primary300.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppThemeData.primary300.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.filter_list, size: 16, color: AppThemeData.primary300),
              const SizedBox(width: 4),
              Text(
                'Active Filters (${activeFilters.length})',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppThemeData.primary300,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: _clearFilters,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.red[100],
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Clear',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.red[700],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: activeFilters
                .map((filter) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: themeChange.getThem()
                            ? AppThemeData.grey800
                            : AppThemeData.grey50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: themeChange.getThem()
                                ? AppThemeData.grey700
                                : AppThemeData.grey200),
                      ),
                      child: Text(
                        filter,
                        style: TextStyle(
                          fontSize: 12,
                          color: themeChange.getThem()
                              ? AppThemeData.grey100
                              : AppThemeData.grey800,
                        ),
                      ),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }

  // NEW: Widget for the search text field
  Widget _buildSearchField() {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextField(
        controller: _searchController,
        style: TextStyle(
            color: themeChange.getThem()
                ? AppThemeData.grey100
                : AppThemeData.grey800),
        decoration: InputDecoration(
          hintText: 'Search by location or user...',
          hintStyle: TextStyle(
              color: themeChange.getThem()
                  ? AppThemeData.grey400
                  : AppThemeData.grey600),
          prefixIcon: Icon(Icons.search,
              color: themeChange.getThem()
                  ? AppThemeData.grey400
                  : AppThemeData.grey600),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                  },
                )
              : null,
          filled: true,
          fillColor:
              themeChange.getThem() ? AppThemeData.grey800 : Colors.white,
          contentPadding:
              const EdgeInsets.symmetric(vertical: 0, horizontal: 20),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide(
                color: themeChange.getThem()
                    ? AppThemeData.grey700
                    : AppThemeData.grey200),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide(
                color: themeChange.getThem()
                    ? AppThemeData.grey700
                    : AppThemeData.grey200),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide(color: AppThemeData.primary300, width: 2),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // THEME CHANGE: Get theme provider instance to be used in the build method
    final themeChange = Provider.of<DarkThemeProvider>(context);

    return Scaffold(
      backgroundColor:
          themeChange.getThem() ? AppThemeData.grey800 : AppThemeData.grey100,
      appBar: AppBar(
        title: const Text('Rides'),
        backgroundColor:
            themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
        foregroundColor:
            themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
        elevation: 0,
        actions: [
          // Filter button with badge
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.filter_list),
                onPressed: _showFilterBottomSheet,
              ),
              if (_getActiveFiltersCount() > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 14,
                      minHeight: 14,
                    ),
                    child: Text(
                      '${_getActiveFiltersCount()}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: fetchSearchHistory,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppThemeData.primary300,
          labelColor: AppThemeData.primary300,
          unselectedLabelColor: themeChange.getThem()
              ? AppThemeData.grey400
              : AppThemeData.grey600,
          tabs: const [
            Tab(
              text: 'Ride Requests',
              icon: Icon(Icons.person),
            ),
            Tab(
              text: 'Ride Offers',
              icon: Icon(Icons.drive_eta),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // NEW: Search field added here
          _buildSearchField(),
          // Active filters display
          _buildActiveFilters(),

          // Tab content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildRideTakersTab(
                  context,
                  isLoading,
                  errorMessage,
                  filteredSearchHistory,
                  _getActiveFiltersCount(),
                  _clearFilters,
                  fetchSearchHistory,
                  _userCache,
                  _showOfferRideBottomSheet,
                  _showRideRequestDetailsBottomSheet,
                ),
                _buildRideGiversTab(
                  context,
                  isLoading,
                  errorMessage,
                  filteredPublishList,
                  _getActiveFiltersCount(),
                  _clearFilters,
                  fetchSearchHistory,
                  _userCache,
                  controller,
                ),
              ],
            ),
          ),
        ],
      ),
      // Floating action button for quick filter access
      floatingActionButton: FloatingActionButton(
        onPressed: _showFilterBottomSheet,
        backgroundColor: AppThemeData.primary300,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Icon(Icons.filter_list, color: Colors.white),
            if (_getActiveFiltersCount() > 0)
              Positioned(
                right: -4,
                top: -4,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 14,
                    minHeight: 14,
                  ),
                  child: Text(
                    '${_getActiveFiltersCount()}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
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

String _getDayOfWeek(String dateString) {
  try {
    final DateFormat formatter = DateFormat(
        'MMMM d, yyyy'); // Adjust format if your requestedDate varies
    final DateTime date = formatter.parse(dateString);
    return DateFormat('EEEE')
        .format(date); // EEEE for full day name (e.g., "Wednesday")
  } catch (e) {
    print("Error parsing date: $e");
    return ''; // Return empty string or handle error appropriately
  }
}

// Custom painter for dotted line
class DottedLinePainter extends CustomPainter {
  final Color color;

  DottedLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;

    const dashHeight = 3.0;
    const dashSpace = 2.0;
    double startY = 0;

    while (startY < size.height) {
      canvas.drawLine(
        Offset(0, startY),
        Offset(0, startY + dashHeight),
        paint,
      );
      startY += dashHeight + dashSpace;
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

// NEW: RideRequestDetailsBottomSheet Widget
// (Keep all existing imports and other code above this class)

// NEW: RideRequestDetailsBottomSheet Widget
class RideRequestDetailsBottomSheet extends StatelessWidget {
  final RecentSearchModel passengerRequest;
  final UserModel? userModel; // To display user details

  const RideRequestDetailsBottomSheet({
    Key? key,
    required this.passengerRequest,
    this.userModel,
  }) : super(key: key);

  @override
  String _formatTimeOfDayString(String timeOfDayString, BuildContext context) {
    // Extract HH and mm from "TimeOfDay(HH:mm)"
    final regex = RegExp(r'TimeOfDay\((\d{2}):(\d{2})\)');
    final match = regex.firstMatch(timeOfDayString);

    if (match != null && match.groupCount == 2) {
      final hour = int.parse(match.group(1)!);
      final minute = int.parse(match.group(2)!);

      // Create a dummy DateTime object to use TimeOfDay's format method
      // The date doesn't matter, only the hour and minute
      final time = TimeOfDay(hour: hour, minute: minute);
      return time.format(context);
    }
    return timeOfDayString; // Return original if parsing fails
  }

  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);

    // Determine the date/time display string based on whether it's recurring
    String formattedDateTimeDisplay;
    if (passengerRequest.isRecurringRide) {
      // Check if it's a recurring ride
      formattedDateTimeDisplay = 'Recurring Ride';
    } else {
      // Check if both date and dateTime are available
      if (passengerRequest.requestedDate != null &&
          passengerRequest.requestedDateTime != null) {
        // Format the Timestamp into a time string (e.g., "10:30 AM")
        // You'll need to import the 'intl' package for this: import 'package:intl/intl.dart';
        final DateFormat timeFormatter = DateFormat.jm(); // Example: 1:30 PM
        // Or DateFormat.Hm(); for 24-hour format: 13:30

        final String formattedTime = timeFormatter.format(passengerRequest
            .requestedDateTime
            .toDate()); // Convert Timestamp to DateTime

        formattedDateTimeDisplay =
            '${passengerRequest.requestedDate}, $formattedTime';
      } else {
        formattedDateTimeDisplay = 'Date & Time not specified';
      }
    }

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color:
            themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: themeChange.getThem()
                  ? AppThemeData.grey600
                  : AppThemeData.grey300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppThemeData.primary300.withOpacity(0.1),
                  Colors.transparent,
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ride Request Details',
                      style: TextStyle(
                        fontSize: 20,
                        fontFamily: AppThemeData.bold,
                        color: themeChange.getThem()
                            ? AppThemeData.grey100
                            : AppThemeData.grey800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Review passenger information',
                      style: TextStyle(
                        fontSize: 13,
                        color: themeChange.getThem()
                            ? AppThemeData.grey400
                            : AppThemeData.grey600,
                      ),
                    ),
                  ],
                ),
                Container(
                  decoration: BoxDecoration(
                    color: themeChange.getThem()
                        ? AppThemeData.grey800
                        : AppThemeData.grey100,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(
                      Icons.close,
                      color: themeChange.getThem()
                          ? AppThemeData.grey400
                          : AppThemeData.grey600,
                    ),
                    padding: const EdgeInsets.all(8),
                  ),
                ),
              ],
            ),
          ),

          // Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // User Info Card
                  if (userModel != null) ...[
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: themeChange.getThem()
                            ? AppThemeData.grey800
                            : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: themeChange.getThem()
                              ? AppThemeData.grey700
                              : AppThemeData.grey200,
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(25),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      AppThemeData.primary300.withOpacity(0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: CircleAvatar(
                              radius: 25,
                              backgroundColor:
                                  AppThemeData.primary300.withOpacity(0.2),
                              backgroundImage: userModel!.profilePic != null &&
                                      userModel!.profilePic!.isNotEmpty
                                  ? NetworkImage(userModel!.profilePic!)
                                  : null,
                              child: userModel!.profilePic == null ||
                                      userModel!.profilePic!.isEmpty
                                  ? Icon(Icons.person,
                                      color: AppThemeData.primary300, size: 24)
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  userModel!.firstName ?? 'Unknown User',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontFamily: AppThemeData.semiBold,
                                    color: themeChange.getThem()
                                        ? AppThemeData.grey100
                                        : AppThemeData.grey800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Passenger',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: themeChange.getThem()
                                        ? AppThemeData.grey400
                                        : AppThemeData.grey600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppThemeData.primary300.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'Verified',
                              style: TextStyle(
                                fontSize: 12,
                                fontFamily: AppThemeData.medium,
                                color: AppThemeData.primary300,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Trip Details Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: themeChange.getThem()
                          ? AppThemeData.grey800
                          : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: themeChange.getThem()
                            ? AppThemeData.grey700
                            : AppThemeData.grey200,
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.blue.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(Icons.route,
                                  color: Colors.blue, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Trip Details',
                              style: TextStyle(
                                fontSize: 14,
                                fontFamily: AppThemeData.semiBold,
                                color: themeChange.getThem()
                                    ? AppThemeData.grey100
                                    : AppThemeData.grey800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Pickup and Dropoff with connecting line
                        Column(
                          children: [
                            _buildLocationRow(
                              icon: Icons.my_location,
                              label: 'From',
                              value: passengerRequest.pickUpAddress ?? 'N/A',
                              themeChange: themeChange,
                              iconColor: Colors.green,
                              isFirst: true,
                            ),
                            Container(
                              margin: const EdgeInsets.only(left: 20),
                              height: 30,
                              width: 2,
                              decoration: BoxDecoration(
                                color: themeChange.getThem()
                                    ? AppThemeData.grey700
                                    : AppThemeData.grey300,
                                borderRadius: BorderRadius.circular(1),
                              ),
                            ),
                            _buildLocationRow(
                              icon: Icons.location_on,
                              label: 'To',
                              value: passengerRequest.dropAddress ?? 'N/A',
                              themeChange: themeChange,
                              iconColor: Colors.red,
                              isFirst: false,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Trip Information Grid (Date/Time and Passengers)
                  Row(
                    children: [
                      Expanded(
                        child: _buildInfoCard(
                          icon: Icons.calendar_today,
                          label: 'Date & Time',
                          value:
                              formattedDateTimeDisplay, // Use the dynamically created string
                          themeChange: themeChange,
                          iconColor: Colors.deepPurple,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildInfoCard(
                          icon: Icons.people,
                          label: 'Passengers',
                          value: passengerRequest.person.toString(),
                          themeChange: themeChange,
                          iconColor: Colors.blue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // NEW: Display recurring days if applicable
                  if (passengerRequest.isRecurringRide &&
                      passengerRequest.recurringDays != null &&
                      passengerRequest.recurringDays!.isNotEmpty)
                    _buildRecurringDaysCard(themeChange, context),
                  const SizedBox(height: 12),

                  // Price Card (if available)
                  if (passengerRequest.userOfferedPrice != null &&
                      passengerRequest.userOfferedPrice!.isNotEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.teal.withOpacity(0.1),
                            Colors.teal.withOpacity(0.05),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.teal.withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.teal.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.attach_money,
                                color: Colors.teal, size: 24),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Offered Price',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: themeChange.getThem()
                                        ? AppThemeData.grey400
                                        : AppThemeData.grey600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '\$${passengerRequest.userOfferedPrice!}',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontFamily: AppThemeData.bold,
                                    color: Colors.teal,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 32),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: themeChange.getThem()
                                ? AppThemeData.grey700
                                : AppThemeData.grey100,
                            foregroundColor: themeChange.getThem()
                                ? AppThemeData.grey200
                                : AppThemeData.grey700,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          child: Text(
                            'Close',
                            style: TextStyle(
                              fontSize: 16,
                              fontFamily: AppThemeData.medium,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Expanded(
                      //   child: ElevatedButton(
                      //     onPressed: () {
                      //       // TODO: Implement actual accept request logic here
                      //       // This might involve showing another bottom sheet for driver to confirm details
                      //       // or navigating to a new screen.
                      //       Navigator.pop(context); // Close this bottom sheet
                      //       // Example: Get.to(() => DriverAcceptRequestScreen(passengerRequest: passengerRequest));
                      //     },
                      //     style: ElevatedButton.styleFrom(
                      //       backgroundColor: AppThemeData.primary300,
                      //       foregroundColor: Colors.white,
                      //       padding: const EdgeInsets.symmetric(vertical: 16),
                      //       shape: RoundedRectangleBorder(
                      //         borderRadius: BorderRadius.circular(12),
                      //       ),
                      //       elevation: 2,
                      //     ),
                      //     child: Text(
                      //       'Accept Request',
                      //       style: TextStyle(
                      //         fontSize: 16,
                      //         fontFamily: AppThemeData.semiBold,
                      //       ),
                      //     ),
                      //   ),
                      // ),
                    ],
                  ),

                  // Bottom safe area
                  SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Helper method to build the recurring days card
  Widget _buildRecurringDaysCard(
      DarkThemeProvider themeChange, BuildContext context) {
    // Sort days for consistent display (optional but good practice)
    final List<String> sortedDays =
        passengerRequest.recurringDays!.keys.toList()
          ..sort((a, b) {
            // Define an order for days of the week
            const dayOrder = {
              'Sunday': 0,
              'Monday': 1,
              'Tuesday': 2,
              'Wednesday': 3,
              'Thursday': 4,
              'Friday': 5,
              'Saturday': 6
            };
            return (dayOrder[a] ?? 99).compareTo(dayOrder[b] ?? 99);
          });

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: themeChange.getThem() ? AppThemeData.grey800 : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: themeChange.getThem()
              ? AppThemeData.grey700
              : AppThemeData.grey200,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.repeat, color: Colors.orange, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                'Recurring Days',
                style: TextStyle(
                  fontSize: 14,
                  fontFamily: AppThemeData.semiBold,
                  color: themeChange.getThem()
                      ? AppThemeData.grey100
                      : AppThemeData.grey800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: sortedDays.map((day) {
              final rawTime = passengerRequest.recurringDays![day];
              final time = passengerRequest.recurringDays![day];
              final formattedTime = _formatTimeOfDayString(rawTime!, context);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(Icons.access_time,
                        size: 16,
                        color: themeChange.getThem()
                            ? AppThemeData.grey400
                            : AppThemeData.grey600),
                    const SizedBox(width: 8),
                    Text(
                      '$day: $formattedTime',
                      style: TextStyle(
                        fontSize: 14,
                        color: themeChange.getThem()
                            ? AppThemeData.grey100
                            : AppThemeData.grey800,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationRow({
    required IconData icon,
    required String label,
    required String value,
    required DarkThemeProvider themeChange,
    required Color iconColor,
    required bool isFirst,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: iconColor, size: 16),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontFamily: AppThemeData.medium,
                  color: themeChange.getThem()
                      ? AppThemeData.grey400
                      : AppThemeData.grey600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13,
                  fontFamily: AppThemeData.medium,
                  color: themeChange.getThem()
                      ? AppThemeData.grey100
                      : AppThemeData.grey800,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String label,
    required String value,
    required DarkThemeProvider themeChange,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: themeChange.getThem() ? AppThemeData.grey800 : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: themeChange.getThem()
              ? AppThemeData.grey700
              : AppThemeData.grey200,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: themeChange.getThem()
                  ? AppThemeData.grey400
                  : AppThemeData.grey600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontFamily: AppThemeData.semiBold,
              color: themeChange.getThem()
                  ? AppThemeData.grey100
                  : AppThemeData.grey800,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}