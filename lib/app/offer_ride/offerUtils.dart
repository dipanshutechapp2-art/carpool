import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:poolmate/app/offer_ride/ride_details_bottomsheet.dart';
import 'package:poolmate/app/publisher_profile/publisher_profile_screen.dart';
import 'package:poolmate/controller/offer_ride_controller.dart';
import 'package:poolmate/model/offer_ride_model.dart';
import 'package:poolmate/model/vehicle_type_model.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:poolmate/utils/fire_store_utils.dart';

Widget buildFilterSection({
  required String title,
  required Widget child,
  required Color textColor,
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
      const SizedBox(height: 12),
      child,
    ],
  );
}

  Color getBookingStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case "confirmed":
        return Colors.green;
      case "completed":
        return Colors.blue;
      case "cancelled":
        return Colors.red;
      case "pending":
      default:
        return Colors.orange;
    }
  }

  Widget buildEmptyView(BuildContext context, dynamic themeChange,dynamic type) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 20),
          Text(
            "No offered rides found",
            style: TextStyle(
              color: themeChange.getThem()
                  ? AppThemeData.warning50
                  : AppThemeData.grey900,
              fontFamily: AppThemeData.semiBold,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            getEmptyMessage(type),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: themeChange.getThem()
                  ? AppThemeData.grey300
                  : AppThemeData.grey600,
              fontFamily: AppThemeData.regular,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  String getEmptyMessage(dynamic viewType) {
    switch (viewType) {
      case "toUser":
        return "You don't have any ride offers yet.\nCheck back later or search for available rides.";
      case "byDriver":
        return "You haven't offered any rides yet.\nStart by creating a new ride offer.";
      case "byRide":
        return "No offers associated with this ride yet.";
      default:
        return "No ride offers available at this time.";
    }
  }


Color getCardColor(dynamic themeChange) {
  return themeChange.getThem() ? AppThemeData.grey800 : Colors.white;
}

// Helper method to get text color based on theme
Color getTextColor(dynamic themeChange) {
  return themeChange.getThem() ? AppThemeData.warning50 : AppThemeData.grey900;
}
String _formatDepartureTime(DateTime dateTime) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final rideDate = DateTime(dateTime.year, dateTime.month, dateTime.day);
  
  if (rideDate == today) {
    return "Today, ${DateFormat('h:mm a').format(dateTime)}";
  } else if (rideDate == today.add(const Duration(days: 1))) {
    return "Tomorrow, ${DateFormat('h:mm a').format(dateTime)}";
  } else {
    return DateFormat('MMM d, h:mm a').format(dateTime);
  }
}

Widget buildRideHeader(OfferedRideModel ride, dynamic themeChange) {
  final String departureTime = ride.createdAt != null
      ? _formatDepartureTime(ride.createdAt!.toDate())
      : "Time not available";

  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(
        departureTime,
        style: TextStyle(
          color: getTextColor(themeChange),
          fontFamily: AppThemeData.semiBold,
          fontSize: 14,
        ),
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: AppThemeData.primary300.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          "\$${ride.price ?? 'N/A'}",
          style: TextStyle(
            color: AppThemeData.primary300,
            fontFamily: AppThemeData.bold,
            fontSize: 16,
          ),
        ),
      ),
    ],
  );
}

Color getSubtitleColor(dynamic themeChange) {
  return themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600;
}

  String truncateLocation(String? location) {
    if (location == null || location.isEmpty) return "Unknown";
    if (location.length <= 15) return location;
    return "${location.substring(0, 15)}...";
  }


 Widget buildStatusBadge(String? status) {
    Color backgroundColor;
    Color textColor = Colors.white;
    String statusText = status?.toUpperCase() ?? "PENDING";

    switch (status) {
      case "accepted":
        backgroundColor = Colors.green;
        break;
      case "rejected":
        backgroundColor = Colors.red;
        break;
      case "completed":
        backgroundColor = Colors.blue;
        break;
      case "pending":
      default:
        backgroundColor = Colors.orange;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        statusText,
        style: TextStyle(
          color: textColor,
          fontFamily: AppThemeData.medium,
          fontSize: 10,
        ),
      ),
    );
  }

  void showRideDetails(OfferedRideModel ride) {
    Get.bottomSheet(
      RideDetailBottomSheet(ride: ride),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  void handleRejectOffer(
      OfferedRideModel ride, OfferedRideController controller) {
    Get.dialog(
      AlertDialog(
        title: const Text("Reject Offer"),
        content: const Text("Are you sure you want to reject this ride offer?"),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back();
              controller.updateRideStatus(ride.id!, "rejected");
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text(
              "Reject",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> getDefaultDriverDetails() {
    return {
      'name': 'Unknown Driver',
      'profilePic': '',
      'rating': 0.0,
      'reviewCount': 0,
      'isVerified': false,
    };
  }
// Helper method to format departure time
Widget buildDriverInfoSection(OfferedRideModel ride, dynamic themeChange) {
    return Row(
      children: [
        Expanded(
            child: GestureDetector(
                onTap: () async {
                  await FireStoreUtils.getUserProfile(ride.driverId!)
                      .then((userModel) {
                    if (userModel != null) {
                      ride.driverId = userModel.id;
                      ride.userName = userModel.firstName;
                      ride.userProfilePic = userModel.profilePic;
                    }
                    if (userModel != null) {
                      Get.to(UserProfileScreen(
                        userModel: userModel,
                      ));
                    }
                  });
                },
                child: buildDriverInfo(ride, themeChange))),
        const SizedBox(width: 12),
        _buildSeatsInfo(ride, themeChange),
        const SizedBox(width: 12),
        _buildRatingInfo(ride, themeChange),
      ],
    );
  }
 Widget buildDriverInfo(OfferedRideModel ride, dynamic themeChange) {
    return FutureBuilder<Map<String, dynamic>>(
      future: ride.driverId != null
          ? _getDriverDetails(ride.driverId!)
          : Future.value(getDefaultDriverDetails()),
      builder: (context, snapshot) {
        final driverDetails = snapshot.data ?? getDefaultDriverDetails();

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDriverAvatar(driverDetails),
            const SizedBox(width: 8),
            Flexible(
              child: _buildDriverNameWithBadge(driverDetails, themeChange),
            ),
          ],
        );
      },
    );
  }

Widget _buildDriverAvatar(Map<String, dynamic> driverDetails) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppThemeData.grey300,
        border: Border.all(
          color: AppThemeData.grey300,
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: (driverDetails['profilePic'] as String).isNotEmpty
            ? Image.network(
                driverDetails['profilePic'] as String,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    _buildDefaultAvatar(),
              )
            : _buildDefaultAvatar(),
      ),
    );
  }

// Default avatar icon
  Widget _buildDefaultAvatar() {
    return Icon(
      Icons.person,
      color: AppThemeData.grey600,
      size: 16,
    );
  }

// Driver name with verification badge
  Widget _buildDriverNameWithBadge(
    Map<String, dynamic> driverDetails,
    dynamic themeChange,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            driverDetails['name'] as String,
            style: TextStyle(
              color: getSubtitleColor(themeChange),
              fontFamily: AppThemeData.medium,
              fontSize: 12,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (driverDetails['isVerified'] == true) ...[
          const SizedBox(width: 4),
          Icon(
            Icons.verified,
            color: AppThemeData.primary300,
            size: 14,
          ),
        ],
      ],
    );
  }

// Seats information badge
  Widget _buildSeatsInfo(OfferedRideModel ride, dynamic themeChange) {
   final int currentPassengers = int.tryParse(ride?.passengerCount ?? '') ?? 1;

    final int totalSeats = 4;
    final bool isAlmostFull = currentPassengers >= 3;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isAlmostFull
            ? Colors.orange.withOpacity(0.1)
            : getSubtitleColor(themeChange).withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isAlmostFull
              ? Colors.orange.withOpacity(0.3)
              : getSubtitleColor(themeChange).withOpacity(0.2),
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.airline_seat_recline_normal,
            size: 12,
            color: isAlmostFull ? Colors.orange : getSubtitleColor(themeChange),
          ),
          const SizedBox(width: 4),
          Text(
            "$currentPassengers/$totalSeats",
            style: TextStyle(
              color:
                  isAlmostFull ? Colors.orange : getSubtitleColor(themeChange),
              fontFamily: AppThemeData.medium,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

// Rating information
  Widget _buildRatingInfo(OfferedRideModel ride, dynamic themeChange) {
  return FutureBuilder<Map<String, dynamic>>(
    future: ride.driverId != null
        ? _getDriverDetails(ride.driverId!)
        : Future.value(getDefaultDriverDetails()),
    builder: (context, snapshot) {
      final driverDetails = snapshot.data ?? getDefaultDriverDetails();
      final double rating = double.tryParse(driverDetails['rating']?.toString() ?? '') ?? 0.0;
final int reviewCount = driverDetails['reviewCount'] ?? 0;

      return Container(
        padding:  EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.amber.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.star,
              color: Colors.amber[600],
              size: 12,
            ),
            const SizedBox(width: 2),
         

Text(
  rating > 0 ? rating.toStringAsFixed(1) : "New Driver",
  style: TextStyle(
    color: getSubtitleColor(themeChange),
    fontFamily: AppThemeData.medium,
    fontSize: 10,
  ),
),

            if (reviewCount > 0 && rating > 0) ...[
              Text(
                " ($reviewCount)",
                style: TextStyle(
                  color: getSubtitleColor(themeChange),
                  fontFamily: AppThemeData.regular,
                  fontSize: 9,
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}

  Map<String, Map<String, dynamic>> driverDetailsCache = {};

 Future<Map<String, dynamic>> _getDriverDetails(String driverId) async {
    // Check if we already have this driver's details cached
    if (driverDetailsCache.containsKey(driverId)) {
      return driverDetailsCache[driverId]!;
    }

    try {
      final driverProfile = await FireStoreUtils.getUserProfile(driverId);
      final driverDetails = {
        'name': driverProfile?.firstName ?? 'Unknown Driver',
        'profilePic': driverProfile?.profilePic ?? '',
        'rating':
            driverProfile?.reviewCount ?? 0.0, // Assuming rating field exists
      };

      // Cache the result
      driverDetailsCache[driverId] = driverDetails;
      return driverDetails;
    } catch (e) {
      print('Error fetching driver details: $e');
      final defaultDetails = {
        'name': 'Unknown Driver',
        'profilePic': '',
        'rating': 0.0,
      };
      driverDetailsCache[driverId] = defaultDetails;
      return defaultDetails;
    }
  }


Widget buildVehicleTypeDropdown({
  required List<VehicleTypeModel> vehicleTypeList,
  required VehicleTypeModel? tempVehicleType,
  required void Function(VehicleTypeModel?) onChanged,
  required bool isDarkTheme,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 0), 
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Vehicle Type',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: isDarkTheme ? Colors.white : Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: isDarkTheme ? AppThemeData.grey700 : AppThemeData.grey50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<VehicleTypeModel>(menuWidth: Get.width * 0.8,
             alignment: AlignmentDirectional.bottomStart,
              value: tempVehicleType ?? vehicleTypeList.first,
              isExpanded: true,
              borderRadius: BorderRadius.circular(12),
              dropdownColor: isDarkTheme ? AppThemeData.grey700 : Colors.white,
              items: vehicleTypeList.map((typeModel) {
                return DropdownMenuItem<VehicleTypeModel>(
                  value: typeModel,
                  child: Text(typeModel.name ?? 'Unknown'),
                );
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    ),
  );
}
//smae for seat dropdown widget   


