import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:developer';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/constant/send_notification.dart';
import 'package:poolmate/model/offer_ride_model.dart';
import 'package:poolmate/model/recent_search_model.dart';
import 'package:poolmate/model/user_model.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:poolmate/utils/fire_store_utils.dart';
import 'package:geolocator/geolocator.dart';
import 'package:poolmate/model/booking_model.dart'; // Import the BookingModel

class FilteredPassengerSearchHistoryScreen extends StatefulWidget {
  final BookingModel rideModel;

  const FilteredPassengerSearchHistoryScreen({
    Key? key,
    required this.rideModel,
  }) : super(key: key);

  @override
  State<FilteredPassengerSearchHistoryScreen> createState() =>
      _FilteredPassengerSearchHistoryScreenState();
}

class _FilteredPassengerSearchHistoryScreenState
    extends State<FilteredPassengerSearchHistoryScreen> {
  bool _isLoading = true;
  List<SearchHistoryWithUserName> _historyList = [];
UserModel userModel = UserModel();
  // Define a threshold for considering locations as "nearby" (in kilometers)
  final double _proximityThreshold = 2.0;
Set<String> offeredUserIds = {};

  @override
  void initState() {
    super.initState();
    _loadFilteredSearchHistory();
  }

Future<void> _loadFilteredSearchHistory() async {
  setState(() {
    _isLoading = true;
  });

  try {
    final pickupLat = widget.rideModel.pickupLocation?.geometry?.location?.lat;
    final pickupLng = widget.rideModel.pickupLocation?.geometry?.location?.lng;
    final dropLat = widget.rideModel.dropLocation?.geometry?.location?.lat;
    final dropLng = widget.rideModel.dropLocation?.geometry?.location?.lng;

    if (pickupLat == null || pickupLng == null || dropLat == null || dropLng == null) {
      throw Exception("Coordinates missing from ride model");
    }

    final currentUserId = FireStoreUtils.getCurrentUid();
    List<RecentSearchModel>? searchHistory = await FireStoreUtils.getAllSearchHistory();

    if (searchHistory != null) {
      List<SearchHistoryWithUserName> filteredHistoryWithNames = [];

      for (var history in searchHistory) {
        // Skip if it's the current user's own search
        if (history.userId == currentUserId) continue;

        if (!_hasValidCoordinates(history)) continue;

        bool isPickupNearby = await _isLocationNearby(
          history.pickUpLocation!.lat!,
          history.pickUpLocation!.lng!,
          pickupLat,
          pickupLng,
        );

        bool isDropNearby = await _isLocationNearby(
          history.dropLocation!.lat!,
          history.dropLocation!.lng!,
          dropLat,
          dropLng,
        );

        bool isSameOrFutureDate = false;
        if (history.createdAt != null) {
          DateTime createdDate;

          if (history.createdAt is Timestamp) {
            createdDate = (history.createdAt as Timestamp).toDate();
          } else if (history.createdAt is DateTime) {
            createdDate = history.createdAt as DateTime;
          } else if (history.createdAt is int) {
            createdDate = DateTime.fromMillisecondsSinceEpoch(history.createdAt as int);
          } else {
            continue;
          }

          final DateTime today = DateTime.now();
          final DateTime todayOnly = DateTime(today.year, today.month, today.day);
          final DateTime createdDateOnly = DateTime(createdDate.year, createdDate.month, createdDate.day);

          isSameOrFutureDate = !createdDateOnly.isBefore(todayOnly);
        }

        if (isPickupNearby && isDropNearby && isSameOrFutureDate) {
          UserModel? userModel = await FireStoreUtils.getUserProfile(history.userId ?? "");

          filteredHistoryWithNames.add(SearchHistoryWithUserName(
            searchModel: history,
            userName: userModel?.firstName ?? "Unknown User",
            userProfile: userModel,
          ));
        }
      }

      setState(() {
        _historyList = filteredHistoryWithNames;
      });
    }
  } catch (e) {
    print("Error loading filtered search history: $e");
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Failed to load search history: $e")),
    );
  } finally {
    setState(() {
      _isLoading = false;
    });
  }
}

  bool _hasValidCoordinates(RecentSearchModel model) {
    return model.pickUpLocation?.lat != null &&
        model.pickUpLocation?.lng != null &&
        model.dropLocation?.lat != null &&
        model.dropLocation?.lng != null;
  }

  Future<bool> _isLocationNearby(
      double lat1, double lng1, double lat2, double lng2) async {
    try {
      double distanceInMeters =
          Geolocator.distanceBetween(lat1, lng1, lat2, lng2);
      double distanceInKm = distanceInMeters / 1000;
      return distanceInKm <= _proximityThreshold;
    } catch (e) {
      print("Error calculating distance: $e");
      return false;
    }
  }

 Future<void> sendRideOfferNotification(String userId) async {
  try {
    String driverId = FireStoreUtils.getCurrentUid();
    UserModel? fetchedUser = await FireStoreUtils.getUserProfile(userId);

    if (fetchedUser != null) {
      userModel = fetchedUser;

     OfferedRideModel offeredRideModel = OfferedRideModel(
  // Original fields
  driverId: driverId,
  userId: userId,
  rideId: widget.rideModel.id,
  userName: userModel.firstName,
  userProfilePic: userModel.profilePic,
  pickUpAddress: widget.rideModel.pickUpAddress,
  dropAddress: widget.rideModel.dropAddress,
  passengerCount: widget.rideModel.totalSeat,
  price: widget.rideModel.pricePerSeat,
  distance: widget.rideModel.distance,
  pickupLocation: widget.rideModel.pickupLocation,
  dropLocation: widget.rideModel.dropLocation,
  status: "pending",
  createdAt: Timestamp.now(),
  
  // ✅ All new fields from BookingModel
  totalSeat: widget.rideModel.totalSeat,
  bookedSeat: widget.rideModel.bookedSeat,
  estimatedTime: widget.rideModel.estimatedTime,
  pricePerSeat: widget.rideModel.pricePerSeat,
  luggageAllowed: widget.rideModel.luggageAllowed,
  bookedUserId: widget.rideModel.bookedUserId,
  cancelledUserId: widget.rideModel.cancelledUserId,
  stopOver: widget.rideModel.stopOver,
  stopOverList: widget.rideModel.stopOverList,
  vehicleInformation: widget.rideModel.vehicleInformation,
  travelPreference: widget.rideModel.travelPreference,
  departureDateTime: widget.rideModel.departureDateTime,
  womenOnly: widget.rideModel.womenOnly,
  driverVerify: widget.rideModel.driverVerify,
  twoPassengerMaxInBack: widget.rideModel.twoPassengerMaxInBack,
  publish: widget.rideModel.publish,
  driverLocation: widget.rideModel.driverLocation,
  isDriverLocationSharing: widget.rideModel.isDriverLocationSharing,
);
      String? offeredRideId = await FireStoreUtils.createOfferedRide(offeredRideModel);

      if (offeredRideId != null) {
        await SendNotification.sendOneNotification(
          token: userModel.fcmToken.toString(),
          type: Constant.ride_offered,
          payload: {
            'offeredRideId': offeredRideId,
            'type': Constant.ride_offered,
          },
        );

        setState(() {
          offeredUserIds.add(userId);
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Ride offer sent successfully!"))
        );
      }
    }
  } catch (e) {
    print("Error sending ride offer: $e");
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Failed to send ride offer: $e"))
    );
  }
}
 
  @override
  Widget build(BuildContext context) {
    final pickupAddress = widget.rideModel.pickUpAddress ?? 'Unknown pickup';
    final dropAddress = widget.rideModel.dropAddress ?? 'Unknown destination';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rides'),
        elevation: 0,
      ),
      body: Column(
        children: [
          // // Summary card showing the current ride details
          // Padding(
          //   padding: const EdgeInsets.all(16.0),
          //   child: Card(
          //     elevation: 3,
          //     shape: RoundedRectangleBorder(
          //       borderRadius: BorderRadius.circular(12),
          //       side: BorderSide(color: Theme.of(context).primaryColor.withOpacity(0.5), width: 1),
          //     ),
          //     child: Padding(
          //       padding: const EdgeInsets.all(16.0),
          //       child: Column(
          //         crossAxisAlignment: CrossAxisAlignment.start,
          //         children: [
          //           Text(
          //             'Current Ride Search:',
          //             style: TextStyle(
          //               fontWeight: FontWeight.bold,
          //               fontSize: 16,
          //               color: Theme.of(context).primaryColor,
          //             ),
          //           ),
          //           const SizedBox(height: 8),
          //           _buildDetailRow(Icons.location_on, "From", pickupAddress),
          //           const SizedBox(height: 8),
          //           _buildDetailRow(Icons.location_on_outlined, "To", dropAddress),
          //           const SizedBox(height: 4),
          //           const Divider(),
          //           const SizedBox(height: 4),
          //           Text(
          //             'Showing searches with both nearby pickup and drop locations',
          //             style: TextStyle(
          //               fontSize: 12,
          //               color: Colors.grey[600],
          //               fontStyle: FontStyle.italic,
          //             ),
          //           ),
          //         ],
          //       ),
          //     ),
          //   ),
          // ),

          // List of filtered search history
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _historyList.isEmpty
                    ? const Center(
                        child: Text('No Ride history found'))
                    : RefreshIndicator(
                        onRefresh: _loadFilteredSearchHistory,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          itemCount: _historyList.length,
                          itemBuilder: (context, index) {
                            final item = _historyList[index];
                            return _buildHistoryItem(item);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: Colors.grey[700]),
        const SizedBox(width: 8),
        SizedBox(
          width: 60,
          child: Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.black87,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryItem(SearchHistoryWithUserName item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundImage: item.userProfile?.profilePic != null &&
                          item.userProfile!.profilePic!.isNotEmpty
                      ? NetworkImage(item.userProfile!.profilePic!)
                      : null,
                  child: item.userProfile?.profilePic == null ||
                          item.userProfile!.profilePic!.isEmpty
                      ? Text(item.userName.isNotEmpty
                          ? item.userName[0].toUpperCase()
                          : "?")
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.userName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Text(
                      //   item.matchType,
                      //   style: TextStyle(
                      //     color: Colors.green[700],
                      //     fontSize: 12,
                      //     fontWeight: FontWeight.w500,
                      //   ),
                      // ),
                    ],
                  ),
                ),
                Text(
                  _formatDate(item.searchModel.createdAt),
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),
            _buildSearchDetails(item.searchModel),
            const SizedBox(height: 16),
        ElevatedButton(
  onPressed: offeredUserIds.contains(item.userProfile?.id)
      ? null
      : () => sendRideOfferNotification(item.userProfile?.id ?? ""),
  style: ElevatedButton.styleFrom(
    backgroundColor: offeredUserIds.contains(item.userProfile?.id)
        ? Colors.grey
        : AppThemeData.primary300,
    foregroundColor: Colors.white,
    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
    ),
  ),
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Icon(Icons.directions_car, color: Colors.white),
      const SizedBox(width: 8),
      Text(
        offeredUserIds.contains(item.userProfile?.id)
            ? "Ride Offered"
            : "Offer Ride",
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    ],
  ),
),
 ],
        ),
      ),
    );
  }

  Widget _buildSearchDetails(RecentSearchModel model) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDetailRowPlain("From", model.pickUpAddress ?? "N/A"),
        const SizedBox(height: 8),
        _buildDetailRowPlain("To", model.dropAddress ?? "N/A"),
        const SizedBox(height: 8),
        _buildDetailRowPlain("Date", _formatDate(model.createdAt)),
        const SizedBox(height: 8),
        _buildDetailRowPlain("Passengers", "${model.person ?? 0}"),
      ],
    );
  }

  Widget _buildDetailRowPlain(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.black87,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  String _formatDate(dynamic date) {
    if (date == null) return "N/A";

    try {
      DateTime dateTime;

      if (date is Timestamp) {
        dateTime = date.toDate(); // Convert Firestore Timestamp to DateTime
      } else if (date is DateTime) {
        dateTime = date;
      } else if (date is int) {
        dateTime = DateTime.fromMillisecondsSinceEpoch(date);
      } else {
        return "N/A";
      }

      final formatter = DateFormat('dd MMM yyyy, hh:mm a'); // Customize format
      return formatter.format(dateTime);
    } catch (e) {
      return "N/A";
    }
  }
}

// Extended helper class to combine search history and user data with match type
class SearchHistoryWithUserName {
  final RecentSearchModel searchModel;
  final String userName;
  final UserModel? userProfile;
  final String matchType;

  SearchHistoryWithUserName({
    required this.searchModel,
    required this.userName,
    this.userProfile,
    this.matchType = "",
  });
}
