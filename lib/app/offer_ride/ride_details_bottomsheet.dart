import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:poolmate/app/publisher_profile/publisher_profile_screen.dart';
import 'package:poolmate/model/offer_ride_model.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:poolmate/utils/dark_theme_provider.dart';
import 'package:poolmate/utils/fire_store_utils.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

class RideDetailBottomSheet extends StatelessWidget {
  final OfferedRideModel ride;

  const RideDetailBottomSheet({
    Key? key,
    required this.ride,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    final backgroundColor = themeChange.getThem()
        ? AppThemeData.grey900
        : Colors.white;
    final textColor = themeChange.getThem()
        ? AppThemeData.warning50
        : AppThemeData.grey900;
    final subtitleColor = themeChange.getThem()
        ? AppThemeData.grey300
        : AppThemeData.grey600;

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle bar
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12),
              width: 60,
              height: 6,
              decoration: BoxDecoration(
                color: themeChange.getThem()
                    ? AppThemeData.grey700
                    : AppThemeData.grey300,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),

          // Title
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Ride Details",
                  style: TextStyle(
                    color: textColor,
                    fontFamily: AppThemeData.bold,
                    fontSize: 20,
                  ),
                ),
                IconButton(
                  onPressed: () => Get.back(),
                  icon: Icon(
                    Icons.close,
                    color: subtitleColor,
                  ),
                ),
              ],
            ),
          ),

          // Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // User information
                  GestureDetector(
                   onTap: ()async{
        await FireStoreUtils.getUserProfile(ride.driverId!).then((userModel) {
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
                  child: _buildUserSection(textColor, subtitleColor)),

                  const SizedBox(height: 20),
                  _buildDivider(themeChange),
                  const SizedBox(height: 20),

                  // Ride information
                  _buildRideInformationSection(textColor, subtitleColor),

                  const SizedBox(height: 20),
                  _buildDivider(themeChange),
                  const SizedBox(height: 20),

                  // Trip details
                  _buildTripDetailsSection(textColor, subtitleColor),

                  const SizedBox(height: 20),
                  _buildDivider(themeChange),
                  const SizedBox(height: 20),

                  // Price details
                  _buildPriceDetailsSection(textColor, subtitleColor),
                ],
              ),
            ),
          ),

          // Bottom button
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: backgroundColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  offset: const Offset(0, -3),
                  blurRadius: 6,
                ),
              ],
            ),
            child: ElevatedButton(
              onPressed: () => Get.back(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppThemeData.primary300,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                "Close",
                style: TextStyle(
                  fontFamily: AppThemeData.semiBold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
    Widget _buildDivider(DarkThemeProvider themeChange) {
    return Divider(
      color: themeChange.getThem()
          ? AppThemeData.grey700
          : AppThemeData.grey300,
      thickness: 1,
    );
  }

  Widget _buildTripDetailsSection(Color textColor, Color subtitleColor) {
    // if (isLoading) {
    //   return Column(
    //     crossAxisAlignment: CrossAxisAlignment.start,
    //     children: [
    //       Container(height: 16, width: 120, color: AppThemeData.grey300),
    //       const SizedBox(height: 12),
    //       Container(height: 14, width: double.infinity, color: AppThemeData.grey300),
    //       const SizedBox(height: 12),
    //       Container(height: 14, width: 200, color: AppThemeData.grey300),
    //     ],
    //   );
    // }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Trip Details",
          style: TextStyle(
            color: textColor,
            fontFamily: AppThemeData.semiBold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Date",
              style: TextStyle(
                color: subtitleColor,
                fontFamily: AppThemeData.regular,
                fontSize: 14,
              ),
            ),
            Text(
              ride.createdAt != null
                  ? DateFormat('MMM dd, yyyy').format(ride.createdAt!.toDate())
                  : "Not specified",
              style: TextStyle(
                color: textColor,
                fontFamily: AppThemeData.medium,
                fontSize: 16,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Row(
        //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
        //   children: [
        //     Text(
        //       "Time",
        //       style: TextStyle(
        //         color: subtitleColor,
        //         fontFamily: AppThemeData.regular,
        //         fontSize: 14,
        //       ),
        //     ),
        //     Text(
        //       ride.createdAt.toString() ?? "Not specified",
        //       style: TextStyle(
        //         color: textColor,
        //         fontFamily: AppThemeData.medium,
        //         fontSize: 16,
        //       ),
        //     ),
        //   ],
        // ),
      ],
    );
  }

  Widget _buildPriceDetailsSection(Color textColor, Color subtitleColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Price Details",
          style: TextStyle(
            color: textColor,
            fontFamily: AppThemeData.semiBold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Price per seat",
              style: TextStyle(
                color: subtitleColor,
                fontFamily: AppThemeData.regular,
                fontSize: 14,
              ),
            ),
            Text(
              ride.price != null ? "\$${ride.price}" : "Not specified",
              style: TextStyle(
                color: textColor,
                fontFamily: AppThemeData.medium,
                fontSize: 16,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Available seats",
              style: TextStyle(
                color: subtitleColor,
                fontFamily: AppThemeData.regular,
                fontSize: 14,
              ),
            ),
            Text(
              ride.passengerCount != null ? "${ride.passengerCount}" : "Not specified",
              style: TextStyle(
                color: textColor,
                fontFamily: AppThemeData.medium,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildUserSection(Color textColor, Color subtitleColor) {
    return Row(
      children: [
        // Profile picture
        Container(
          width: 70,
          height: 70,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppThemeData.grey300,
          ),
          child: ride.userProfilePic != null && ride.userProfilePic!.isNotEmpty
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(35),
                  child: Image.network(
                    ride.userProfilePic!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Icon(
                        Icons.person,
                        color: AppThemeData.grey600,
                        size: 40,
                      );
                    },
                  ),
                )
              : Icon(
                  Icons.person,
                  color: AppThemeData.grey600,
                  size: 40,
                ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ride.userName ?? "Unknown User",
                style: TextStyle(
                  color: textColor,
                  fontFamily: AppThemeData.semiBold,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 4),
              if (ride.createdAt != null)
                Text(
                  "Offered on ${DateFormat('MMM dd, yyyy').format(ride.createdAt!.toDate())}",
                  style: TextStyle(
                    color: subtitleColor,
                    fontFamily: AppThemeData.regular,
                    fontSize: 14,
                  ),
                ),
              const SizedBox(height: 8),
              _buildStatusBadge(ride.status),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(String? status) {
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
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildRideInformationSection(Color textColor, Color subtitleColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Ride Information",
          style: TextStyle(
            color: textColor,
            fontFamily: AppThemeData.semiBold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 16),
        
        // Pickup and drop locations
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Icon(
                  Icons.circle,
                  color: AppThemeData.primary300,
                  size: 16,
                ),
                Container(
                  width: 2,
                  height: 50,
                  color: AppThemeData.grey400,
                ),
                Icon(
                  Icons.location_on,
                  color: Colors.red,
                  size: 16,
                ),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Pickup Location",
                        style: TextStyle(
                          color: subtitleColor,
                          fontFamily: AppThemeData.regular,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ride.pickUpAddress ?? "Not specified",
                        style: TextStyle(
                          color: textColor,
                          fontFamily: AppThemeData.medium,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Drop-off Location",
                        style: TextStyle(
                          color: subtitleColor,
                          fontFamily: AppThemeData.regular,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ride.dropAddress ?? "Not specified",
                        style: TextStyle(
                          color: textColor,
                          fontFamily: AppThemeData.medium,
                          fontSize: 14,
                        ),
                      ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
  }}
  /*
  with view button 
  import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:poolmate/app/publisher_profile/publisher_profile_screen.dart';
import 'package:poolmate/model/offer_ride_model.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:poolmate/utils/dark_theme_provider.dart';
import 'package:poolmate/utils/fire_store_utils.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

class RideDetailBottomSheet extends StatelessWidget {
  final OfferedRideModel ride;

  const RideDetailBottomSheet({
    Key? key,
    required this.ride,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    final backgroundColor = themeChange.getThem() ? AppThemeData.grey900 : Colors.white;
    final textColor = themeChange.getThem() ? AppThemeData.warning50 : AppThemeData.grey900;
    final subtitleColor = themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600;

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle bar
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12),
              width: 60,
              height: 6,
              decoration: BoxDecoration(
                color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey300,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),

          // Title
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Ride Details",
                  style: TextStyle(
                    color: textColor,
                    fontFamily: AppThemeData.bold,
                    fontSize: 20,
                  ),
                ),
                IconButton(
                  onPressed: () => Get.back(),
                  icon: Icon(
                    Icons.close,
                    color: subtitleColor,
                  ),
                ),
              ],
            ),
          ),

          // Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // User information
                  GestureDetector(
                      onTap: () async {
                        await FireStoreUtils.getUserProfile(ride.driverId!).then((userModel) {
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
                      child: _buildUserSection(textColor, subtitleColor)),

                  const SizedBox(height: 20),
                  _buildDivider(themeChange),
                  const SizedBox(height: 20),

                  // Ride information
                  _buildRideInformationSection(textColor, subtitleColor),

                  const SizedBox(height: 20),
                  _buildDivider(themeChange),
                  const SizedBox(height: 20),

                  // Trip details
                  _buildTripDetailsSection(textColor, subtitleColor),

                  const SizedBox(height: 20),
                  _buildDivider(themeChange),
                  const SizedBox(height: 20),

                  // Price details
                  _buildPriceDetailsSection(textColor, subtitleColor),
                ],
              ),
            ),
          ),

          // Bottom buttons
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: backgroundColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  offset: const Offset(0, -3),
                  blurRadius: 6,
                ),
              ],
            ),
            child: Row(
              children: [
                // Close Button
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Get.back(),
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: themeChange.getThem() ? AppThemeData.grey800 : AppThemeData.grey200,
                      foregroundColor: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      "Close",
                      style: TextStyle(
                        fontFamily: AppThemeData.semiBold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                // See Full Button
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                        Get.to(const BookedDetailsScreen(),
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
                      // Add navigation to a full details screen or other action
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppThemeData.primary300,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      "View",
                      style: TextStyle(
                        fontFamily: AppThemeData.semiBold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider(DarkThemeProvider themeChange) {
    return Divider(
      color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey300,
      thickness: 1,
    );
  }

  Widget _buildTripDetailsSection(Color textColor, Color subtitleColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Trip Details",
          style: TextStyle(
            color: textColor,
            fontFamily: AppThemeData.semiBold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Date",
              style: TextStyle(
                color: subtitleColor,
                fontFamily: AppThemeData.regular,
                fontSize: 14,
              ),
            ),
            Text(
              ride.createdAt != null ? DateFormat('MMM dd, yyyy').format(ride.createdAt!.toDate()) : "Not specified",
              style: TextStyle(
                color: textColor,
                fontFamily: AppThemeData.medium,
                fontSize: 16,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildPriceDetailsSection(Color textColor, Color subtitleColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Price Details",
          style: TextStyle(
            color: textColor,
            fontFamily: AppThemeData.semiBold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Price per seat",
              style: TextStyle(
                color: subtitleColor,
                fontFamily: AppThemeData.regular,
                fontSize: 14,
              ),
            ),
            Text(
              ride.price != null ? "\$${ride.price}" : "Not specified",
              style: TextStyle(
                color: textColor,
                fontFamily: AppThemeData.medium,
                fontSize: 16,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Available seats",
              style: TextStyle(
                color: subtitleColor,
                fontFamily: AppThemeData.regular,
                fontSize: 14,
              ),
            ),
            Text(
              ride.passengerCount != null ? "${ride.passengerCount}" : "Not specified",
              style: TextStyle(
                color: textColor,
                fontFamily: AppThemeData.medium,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildUserSection(Color textColor, Color subtitleColor) {
    return Row(
      children: [
        // Profile picture
        Container(
          width: 70,
          height: 70,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppThemeData.grey300,
          ),
          child: ride.userProfilePic != null && ride.userProfilePic!.isNotEmpty
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(35),
                  child: Image.network(
                    ride.userProfilePic!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Icon(
                        Icons.person,
                        color: AppThemeData.grey600,
                        size: 40,
                      );
                    },
                  ),
                )
              : Icon(
                  Icons.person,
                  color: AppThemeData.grey600,
                  size: 40,
                ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ride.userName ?? "Unknown User",
                style: TextStyle(
                  color: textColor,
                  fontFamily: AppThemeData.semiBold,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 4),
              if (ride.createdAt != null)
                Text(
                  "Offered on ${DateFormat('MMM dd, yyyy').format(ride.createdAt!.toDate())}",
                  style: TextStyle(
                    color: subtitleColor,
                    fontFamily: AppThemeData.regular,
                    fontSize: 14,
                  ),
                ),
              const SizedBox(height: 8),
              _buildStatusBadge(ride.status),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(String? status) {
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
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildRideInformationSection(Color textColor, Color subtitleColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Ride Information",
          style: TextStyle(
            color: textColor,
            fontFamily: AppThemeData.semiBold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 16),

        // Pickup and drop locations
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Icon(
                  Icons.circle,
                  color: AppThemeData.primary300,
                  size: 16,
                ),
                Container(
                  width: 2,
                  height: 50,
                  color: AppThemeData.grey400,
                ),
                const Icon(
                  Icons.location_on,
                  color: Colors.red,
                  size: 16,
                ),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Pickup Location",
                        style: TextStyle(
                          color: subtitleColor,
                          fontFamily: AppThemeData.regular,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ride.pickUpAddress ?? "Not specified",
                        style: TextStyle(
                          color: textColor,
                          fontFamily: AppThemeData.medium,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Drop-off Location",
                        style: TextStyle(
                          color: subtitleColor,
                          fontFamily: AppThemeData.regular,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ride.dropAddress ?? "Not specified",
                        style: TextStyle(
                          color: textColor,
                          fontFamily: AppThemeData.medium,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
*/