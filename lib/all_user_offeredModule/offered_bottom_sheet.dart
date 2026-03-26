// MODIFIED WIDGET: Bottom sheet now filters rides based on route and time.
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
// import 'package:poolmate/all_user_offeredModule/alluser_search.dart'; // Keep this if calculateDistance is there
import 'package:poolmate/constant/collection_name.dart';
import 'package:poolmate/model/booking_model.dart';
import 'package:poolmate/model/recent_search_model.dart';
import 'package:poolmate/utils/fire_store_utils.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math'; // For mathematical operations in calculateDistance
import 'package:provider/provider.dart'; // Import provider
import 'package:poolmate/utils/dark_theme_provider.dart'; // Import your DarkThemeProvider
import 'package:poolmate/themes/app_them_data.dart'; // Import your AppThemeData

// Haversine formula for distance calculation (in kilometers)
// If you have this in alluser_search.dart, you can remove this function
// and ensure the import is correct.
double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
  const double R = 6371; // Radius of Earth in kilometers

  final double latDistance = _degreesToRadians(lat2 - lat1);
  final double lonDistance = _degreesToRadians(lon2 - lon1);

  final double a = sin(latDistance / 2) * sin(latDistance / 2) +
      cos(_degreesToRadians(lat1)) * cos(_degreesToRadians(lat2)) *
          sin(lonDistance / 2) * sin(lonDistance / 2);
  final double c = 2 * atan2(sqrt(a), sqrt(1 - a));
  return R * c; // Distance in kilometers
}

double _degreesToRadians(double degrees) {
  return degrees * pi / 180;
}

class OfferRideBottomSheet extends StatefulWidget {
  final RecentSearchModel passengerRequest;
  final Function(BookingModel driverRide) onOfferRide;

  const OfferRideBottomSheet({
    Key? key,
    required this.passengerRequest,
    required this.onOfferRide,
  }) : super(key: key);

  @override
  _OfferRideBottomSheetState createState() => _OfferRideBottomSheetState();
}

class _OfferRideBottomSheetState extends State<OfferRideBottomSheet> {
  List<BookingModel> _driverRides = [];
  BookingModel? _selectedRide;
  bool _isLoading = true;
  bool _isSendingOffer = false; // NEW: State variable for loading on button press

  @override
  void initState() {
    super.initState();
    _fetchAndFilterDriverRides();
  }

  Future<void> _fetchAndFilterDriverRides() async {
    setState(() => _isLoading = true);
    try {
      final currentUserId = FireStoreUtils.getCurrentUid();
      print('Fetching rides for current user: $currentUserId'); // DEBUG
      final snapshot = await FirebaseFirestore.instance
          .collection(CollectionName.publishedRides)
          .where('createdBy', isEqualTo: currentUserId)
          .where('status', whereIn: ['placed', 'active']).get();
      print('printign this inside fetch function');
      print('Fetched ${snapshot.docs.length} documents from publishedRides.'); // DEBUG

      final allRides = snapshot.docs
          .map((doc) => BookingModel.fromJson(doc.data()))
          .toList();

      print('Parsed ${allRides.length} BookingModel objects from snapshot.'); // DEBUG
      for (int i = 0; i < allRides.length; i++) {
        print('  All Ride ${i + 1}: ${allRides[i].pickUpAddress} to ${allRides[i].dropAddress} (Departure: ${allRides[i].departureDateTime?.toDate()})'); // DEBUG
      }

      final passengerRequest = widget.passengerRequest;
      final List<BookingModel> matchingRides = [];
      const double maxDistanceKm = 10.0; // Match within a 10km radius.
      const int timeWindowHours = 3; // Match within a +/- 3 hour window from request time.

      print('Passenger Request Details:'); // DEBUG
      print('  Pickup Address: ${passengerRequest.pickUpAddress}'); // DEBUG
      print('  Drop Address: ${passengerRequest.dropAddress}'); // DEBUG
      print('  Requested Date: ${passengerRequest.requestedDate}'); // DEBUG
      print('  Requested Time: ${passengerRequest.requestedDateTime}'); // DEBUG

      // IMPORTANT: RecentSearchModel lacks a dedicated 'desired departure time'.
      // Using 'createdAt' as a proxy. For more accurate time matching,
      // consider adding a 'requestedDepartureDateTime' field to RecentSearchModel.
      final requestTime = passengerRequest.createdAt?.toDate();
      print('  Passenger Request createdAt (used as proxy time): $requestTime'); // DEBUG

      final passengerPickupLat = passengerRequest.pickUpLocation?.lat;
      final passengerPickupLng = passengerRequest.pickUpLocation?.lng;
      final passengerDropoffLat = passengerRequest.dropLocation?.lat;
      final passengerDropoffLng = passengerRequest.dropLocation?.lng;

      print('  Passenger Pickup Lat/Lng: $passengerPickupLat, $passengerPickupLng'); // DEBUG
      print('  Passenger Dropoff Lat/Lng: $passengerDropoffLat, $passengerDropoffLng'); // DEBUG

      if (passengerPickupLat != null &&
          passengerPickupLng != null &&
          passengerDropoffLat != null &&
          passengerDropoffLng != null) {
        print('Passenger request has valid pickup and dropoff coordinates. Proceeding with filtering.'); // DEBUG
        for (final ride in allRides) {
          print('\n--- Evaluating Driver Ride: ${ride.pickUpAddress} to ${ride.dropAddress} ---'); // DEBUG
          // 1. Time Match
          bool timeMatch = false;
          if (requestTime != null && ride.departureDateTime != null) {
            final rideTime = ride.departureDateTime!.toDate();
            final difference = rideTime.difference(requestTime);
            print('  Driver Ride Departure Time: $rideTime'); // DEBUG
            print('  Time Difference (Driver - Passenger): $difference'); // DEBUG
            // Check if the driver's ride departs after or around the passenger's request time
            // and within the defined window.
            if (!difference.isNegative && // Driver ride is not in the past relative to request
                difference.inHours.abs() <= timeWindowHours) { // Within +/- timeWindowHours
              timeMatch = true;
              print('  Time Match: TRUE (Difference: ${difference.inHours} hours, within +/- $timeWindowHours hours)'); // DEBUG
            } else {
              print('  Time Match: FALSE (Difference: ${difference.inHours} hours, not within range)'); // DEBUG
            }
          } else {
            // If either requestTime or ride.departureDateTime is null, we can't compare times.
            // For now, we'll consider it a match to prioritize route.
            // A more robust solution might require both times to be present.
            timeMatch = true;
            print('  Time Match: TRUE (No specific request/ride time for comparison or missing data)'); // DEBUG
          }

          // 2. Route Match
          bool routeMatch = false;
          final driverPickupLat = ride.pickupLocation?.geometry?.location?.lat;
          final driverPickupLng = ride.pickupLocation?.geometry?.location?.lng;
          final driverDropoffLat = ride.dropLocation?.geometry?.location?.lat;
          final driverDropoffLng = ride.dropLocation?.geometry?.location?.lng;

          print('  Driver Pickup Lat/Lng: $driverPickupLat, $driverPickupLng'); // DEBUG
          print('  Driver Dropoff Lat/Lng: $driverDropoffLat, $driverDropoffLng'); // DEBUG

          if (driverPickupLat != null &&
              driverPickupLng != null &&
              driverDropoffLat != null &&
              driverDropoffLng != null) {
            final pickupDistance = calculateDistance(passengerPickupLat,
                passengerPickupLng, driverPickupLat, driverPickupLng);
            final dropoffDistance = calculateDistance(passengerDropoffLat,
                passengerDropoffLng, driverDropoffLat, driverDropoffLng);

            print('  Pickup Distance: ${pickupDistance.toStringAsFixed(2)} km (Max: ${maxDistanceKm.toStringAsFixed(2)} km)'); // DEBUG
            print('  Dropoff Distance: ${dropoffDistance.toStringAsFixed(2)} km (Max: ${maxDistanceKm.toStringAsFixed(2)} km)'); // DEBUG

            if (pickupDistance <= maxDistanceKm &&
                dropoffDistance <= maxDistanceKm) {
              routeMatch = true;
              print('  Route Match: TRUE (Both pickup and dropoff distances within ${maxDistanceKm.toStringAsFixed(2)} km)'); // DEBUG
            } else {
              print('  Route Match: FALSE'); // DEBUG
            }
          } else {
            print('  Route Match: FALSE (Driver ride missing valid coordinates)'); // DEBUG
          }

          if (timeMatch && routeMatch) {
            matchingRides.add(ride);
            print('  Ride ADDED to matchingRides (Both Time and Route Match criteria met).'); // DEBUG
          } else {
            print('  Ride NOT ADDED to matchingRides (Time Match: $timeMatch, Route Match: $routeMatch).'); // DEBUG
          }
        }
      } else {
        print('Passenger request is missing pickup or dropoff coordinates. Cannot perform spatial filtering.'); // DEBUG
      }

      setState(() {
        _driverRides = matchingRides; // Use the filtered list
        print('Final number of _driverRides after filtering: ${_driverRides.length}'); // DEBUG
        if (matchingRides.length == 1) {
          _selectedRide = matchingRides.first; // Auto-select if only one match
          print('Auto-selected the only matching ride.'); // DEBUG
        } else {
          _selectedRide = null; // Clear selection if no or multiple matches
          print('No ride auto-selected (0 or >1 matches).'); // DEBUG
        }
        _isLoading = false;
      });
    } catch (e) {
      print("Error fetching and filtering driver rides: $e"); // DEBUG
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Failed to fetch your rides: $e")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Access the themeChange provider
    final themeChange = Provider.of<DarkThemeProvider>(context);

    return SingleChildScrollView(
      child: Container(
        // Set the background color of the bottom sheet based on the theme
        color: themeChange.getThem() ? AppThemeData.grey800 : AppThemeData.grey50,
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            left: 16,
            right: 16,
            top: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Offer a Ride",
                style: Theme.of(context).textTheme.titleLarge!.copyWith(
                    color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey900)),
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                text: 'For passenger requesting: \n',
                style: TextStyle(
                    color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600),
                children: [
                  TextSpan(
                    text:
                        '${widget.passengerRequest.pickUpAddress} to ${widget.passengerRequest.dropAddress}',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey900),
                  ),
                ],
              ),
            ),
            Divider(color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey300, height: 24),
            Text("Select a matching ride:",
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey900)),
            const SizedBox(height: 8),
            _buildRidesList(),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _selectedRide == null || _isSendingOffer
                    ? null
                    : () async {
                        setState(() {
                          _isSendingOffer = true;
                        });

                        try {
                          await widget.onOfferRide(_selectedRide!);
                          if (mounted) {
                            Navigator.pop(context);
                          }
                        } catch (e) {
                          print("Error sending offer from bottom sheet: $e");
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text("Failed to send offer: $e"))
                            );
                          }
                        } finally {
                          if (mounted) {
                            setState(() {
                              _isSendingOffer = false;
                            });
                          }
                        }
                      },
                style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12))),
                child: _isSendingOffer
                    ? const CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      )
                    : const Text("Confirm & Send Offer"),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildRidesList() {
    final themeChange = Provider.of<DarkThemeProvider>(context); // Access theme provider here too

    if (_isLoading) {
      return Center(
          child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(
            themeChange.getThem() ? AppThemeData.primary300 : AppThemeData.primary300),
        ),
      ));
    }
    if (_driverRides.isEmpty) {
      return Center(
          child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24.0),
        child: Text(
          "You have no active rides that match this request's route and time window.",
          textAlign: TextAlign.center,
          style: TextStyle(
            color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey700,
          ),
        ),
      ));
    }
    return LimitedBox(
      maxHeight: 250, // prevent bottom sheet from becoming too tall
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: _driverRides.length,
        itemBuilder: (context, index) {
          final ride = _driverRides[index];
          String departureTime = "N/A";
          if (ride.departureDateTime != null) {
            departureTime = DateFormat('MMM dd, hh:mm a')
                .format(ride.departureDateTime!.toDate());
          }
          return Card(
            margin: const EdgeInsets.symmetric(vertical: 4),
            // Card background color
            color: _selectedRide?.id == ride.id
                ? (themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.primary50)
                : (themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey100),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(
                  // Card border color
                  color: _selectedRide?.id == ride.id
                      ? AppThemeData.primary300
                      : (themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey300),
                  width: 1.5,
                )),
            child: RadioListTile<BookingModel>(
              title: Text("${ride.pickUpAddress} to ${ride.dropAddress}",
                  style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey900)),
              subtitle: Text("Departs: $departureTime",
                  style: TextStyle(
                      color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey700)),
              value: ride,
              groupValue: _selectedRide,
              activeColor: AppThemeData.primary300, // Radio button active color
              onChanged: (BookingModel? value) {
                setState(() {
                  _selectedRide = value;
                });
              },
            ),
          );
        },
      ),
    );
  }
}