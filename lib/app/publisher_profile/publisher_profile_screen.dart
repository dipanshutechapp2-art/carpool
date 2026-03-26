import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:poolmate/app/chat/chat_screen.dart';
import 'package:poolmate/app/rating_view_screen/rating_view_screen.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/model/user_model.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:poolmate/themes/responsive.dart';
import 'package:poolmate/utils/dark_theme_provider.dart';
import 'package:poolmate/utils/network_image_widget.dart';
import 'package:provider/provider.dart';

class UserProfileScreen extends StatelessWidget {
  final UserModel userModel;

  const UserProfileScreen({Key? key, required this.userModel}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);

    return Scaffold(
      backgroundColor: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
      appBar: AppBar(
        backgroundColor: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
          ),
          onPressed: () => Get.back(),
        ),
        title: Text(
          "Profile".tr,
          style: TextStyle(
            color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
            fontFamily: AppThemeData.semiBold,
            fontSize: 18,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: themeChange.getThem() ? AppThemeData.grey800 : AppThemeData.grey50,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Profile Picture with Verify Icon
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(80),
                        child: NetworkImageWidget(
                          imageUrl: userModel.profilePic.toString(),
                          height: Responsive.width(30, context),
                          width: Responsive.width(30, context),
                        ),
                      ),
                      if (userModel.isVerify == true)
                        Positioned(
                          bottom: 5,
                          right: 5,
                          child: SvgPicture.asset(
                            "assets/icons/ic_verify.svg",
                            height: 32,
                            width: 32,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Full Name
                  Text(
                    userModel.fullName(),
                    style: TextStyle(
                      color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey900,
                      fontFamily: AppThemeData.bold,
                      fontSize: 22,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Rating and Review Count
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        Constant.calculateReview(
                          reviewCount: userModel.reviewCount,
                          reviewSum: userModel.reviewSum,
                        ),
                        style: TextStyle(
                          color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey700,
                          fontFamily: AppThemeData.medium,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Icon(
                        Icons.star,
                        size: 18,
                        color: Colors.amber,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "•",
                        style: TextStyle(
                          color: AppThemeData.grey500,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () {
                          Get.to(const RatingViewScreen(), arguments: {"receiverUserId": userModel.id});
                        },
                        child: Text(
                          "${double.parse(userModel.reviewCount ?? "0").toStringAsFixed(0)} Ratings",
                          style: TextStyle(
                            decoration: TextDecoration.underline,
                            decorationColor: AppThemeData.primary300,
                            color: AppThemeData.primary300,
                            fontFamily: AppThemeData.medium,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Contact Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildActionButton(
                        context,
                        icon: "assets/icons/ic_call.svg",
                        label: "Call",
                        onTap: () async {
                          await Constant.makePhoneCall(
                            "${userModel.countryCode} ${userModel.phoneNumber}",
                          );
                        },
                      ),
                      const SizedBox(width: 16),
                      _buildActionButton(
                        context,
                        icon: "assets/icons/ic_chat.svg",
                        label: "Message",
                        onTap: () {
                          Get.to(const ChatScreen(), arguments: {
                            "receiverModel": userModel,
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Bio Section
            if (userModel.bio != null && userModel.bio!.isNotEmpty)
              _buildInfoSection(
                context,
                title: "Bio",
                themeChange: themeChange,
                child: Text(
                  userModel.bio!,
                  style: TextStyle(
                    color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey700,
                    fontFamily: AppThemeData.regular,
                    fontSize: 16,
                  ),
                ),
              ),

            // Personal Info Section
            _buildInfoSection(
              context,
              title: "Personal Information",
              themeChange: themeChange,
              child: Column(
                children: [
                  if (userModel.email != null && userModel.email!.isNotEmpty)
                    _buildInfoItem(
                      icon: Icons.email_outlined,
                      title: "Email",
                      value: userModel.email!,
                      themeChange: themeChange,
                    ),
                  if (userModel.phoneNumber != null && userModel.phoneNumber!.isNotEmpty)
                    _buildInfoItem(
                      icon: Icons.phone_outlined,
                      title: "Phone",
                      value: "${userModel.countryCode} ${userModel.phoneNumber}",
                      themeChange: themeChange,
                    ),
                  if (userModel.gender != null && userModel.gender!.isNotEmpty)
                    _buildInfoItem(
                      icon: Icons.person_outline,
                      title: "Gender",
                      value: userModel.gender!,
                      themeChange: themeChange,
                    ),
                  if (userModel.dateOfBirth != null && userModel.dateOfBirth!.isNotEmpty)
                    _buildInfoItem(
                      icon: Icons.cake_outlined,
                      title: "Date of Birth",
                      value: userModel.dateOfBirth!,
                      themeChange: themeChange,
                    ),
                  if (userModel.occupation != null && userModel.occupation!.isNotEmpty)
                    _buildInfoItem(
                      icon: Icons.work_outline,
                      title: "Occupation",
                      value: userModel.occupation!,
                      themeChange: themeChange,
                    ),
                  if (userModel.address != null && userModel.address!.isNotEmpty)
                    _buildInfoItem(
                      icon: Icons.location_on_outlined,
                      title: "Address",
                      value: userModel.address!,
                      themeChange: themeChange,
                    ),
                ],
              ),
            ),

            // Travel Preferences Section
            if (userModel.travelPreference != null)
              _buildInfoSection(
                context,
                title: "Travel Preferences",
                themeChange: themeChange,
                child: Column(
                  children: [
                    if (userModel.travelPreference!.chattiness != null)
                      _buildInfoItem(
                        icon: Icons.chat_bubble_outline,
                        title: "Chattiness",
                        value: userModel.travelPreference!.chattiness!,
                        themeChange: themeChange,
                      ),
                    if (userModel.travelPreference!.smoking != null)
                      _buildInfoItem(
                        icon: Icons.smoking_rooms_outlined,
                        title: "Smoking",
                        value: userModel.travelPreference!.smoking!,
                        themeChange: themeChange,
                      ),
                    if (userModel.travelPreference!.music != null)
                      _buildInfoItem(
                        icon: Icons.music_note_outlined,
                        title: "Music",
                        value: userModel.travelPreference!.music!,
                        themeChange: themeChange,
                      ),
                    if (userModel.travelPreference!.pets != null)
                      _buildInfoItem(
                        icon: Icons.pets_outlined,
                        title: "Pets",
                        value: userModel.travelPreference!.pets!,
                        themeChange: themeChange,
                      ),
                  ],
                ),
              ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
    required String icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: AppThemeData.primary300,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(
              icon,
              height: 20,
              width: 20,
              color: Colors.white,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontFamily: AppThemeData.semiBold,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoSection(
    BuildContext context, {
    required String title,
    required Widget child,
    required DarkThemeProvider themeChange,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: themeChange.getThem() ? AppThemeData.grey800 : AppThemeData.grey50,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey900,
              fontFamily: AppThemeData.semiBold,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildInfoItem({
    required IconData icon,
    required String title,
    required String value,
    required DarkThemeProvider themeChange,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 22,
            color: AppThemeData.primary300,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600,
                    fontFamily: AppThemeData.medium,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                    fontFamily: AppThemeData.regular,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}