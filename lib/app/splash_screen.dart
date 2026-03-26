import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:poolmate/controller/splash_controller.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:poolmate/utils/dark_theme_provider.dart';
import 'package:provider/provider.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    return GetBuilder<SplashController>(
      init: SplashController(),
      builder: (controller) {
        return Scaffold(
          backgroundColor: themeChange.getThem() 
              ? AppThemeData.grey900 // Dark background
              : AppThemeData.grey50,  // Light background
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Image.asset(
                  "assets/images/ic_logo.png",
                  height: 150,
                ),
                const SizedBox(height: 20),
                Text(
                  "Share Your Journey, Share the Fun".tr,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    color: themeChange.getThem() 
                        ? AppThemeData.grey50      // Light text on dark background
                        : AppThemeData.primary300, // Dark text on light background
                    fontFamily: AppThemeData.medium,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}