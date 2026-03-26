import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:poolmate/app/home_screen/datepicker_screen.dart';
import 'package:poolmate/controller/home_controller.dart';
import 'package:poolmate/model/recent_search_model.dart';
import 'package:provider/provider.dart';
import 'package:poolmate/app/prefered_route/prefer_route_controller.dart';
import 'package:poolmate/model/prefredRouteModel.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:poolmate/utils/dark_theme_provider.dart';

class PreferredRoutesScreen extends StatefulWidget {
  final bool showAppBar;

  const PreferredRoutesScreen({Key? key, this.showAppBar = true}) : super(key: key);

  @override
  State<PreferredRoutesScreen> createState() => _PreferredRoutesScreenState();
}

class _PreferredRoutesScreenState extends State<PreferredRoutesScreen> {
  final homeController = Get.put(HomeController());
  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    return GetX<PreferredRoutesController>(
      init: PreferredRoutesController(),
      builder: (controller) {
        return Scaffold(
          backgroundColor: themeChange.getThem() ? AppThemeData.grey800 : AppThemeData.grey100,
          appBar: widget.showAppBar
              ? AppBar(
                  backgroundColor: themeChange.getThem() ? AppThemeData.grey800 : AppThemeData.grey100,
                  elevation: 0,
                  title: Text(
                    "Preferred Routes".tr,
                    style: TextStyle(
                      color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                      fontFamily: AppThemeData.semiBold,
                      fontSize: 16,
                    ),
                  ),
                  leading: IconButton(
                    onPressed: () {
                      Get.back();
                    },
                    icon: Icon(
                      Icons.arrow_back,
                      color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                    ),
                  ),
                )
              : null,
          body: controller.isLoading.value
              ? Center(child: CircularProgressIndicator(color: AppThemeData.primary300))
              : controller.preferredRoutes.isEmpty
                  ? _buildEmptyRoutes(themeChange)
                  : _buildRoutesList(controller, themeChange),
        );
      },
    );
  }

  Widget _buildEmptyRoutes(DarkThemeProvider themeChange) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.route,
            size: 80,
            color: AppThemeData.grey500,
          ),
          const SizedBox(height: 16),
          Text(
            "No preferred routes found".tr,
            style: TextStyle(
              fontSize: 18,
              color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              "Add your frequently used routes for quick access".tr,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoutesList(PreferredRoutesController controller, DarkThemeProvider themeChange) {
    return ListView.separated(
      padding: const EdgeInsets.all(0),
      itemCount: controller.preferredRoutes.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        return _buildPreferredRouteItem(
          controller.preferredRoutes[index],
          themeChange,
          controller,
        );
      },
    );
  }

  Widget _buildPreferredRouteItem(
    PreferredRouteModel route,
    DarkThemeProvider themeChange,
    PreferredRoutesController controller,
  ) {
    return Dismissible(
      key: Key(route.id ?? DateTime.now().toIso8601String()),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) {
        controller.removePreferredRoute(route.id!);
      },
      child: InkWell(
          onTap: () {
  print('printing this route ${route.toJson()}');
  print('printing this as ${RecentSearchModel.fromJson(route.toJson()).toJson()}');
  // final HomeController homeController = Get.find<HomeController>();

  final recentSearch = RecentSearchModel.fromJson(route.toJson());

  if (route.createdAt != null && route.createdAt!.toDate().isBefore(DateTime.now().subtract(const Duration(days: 1)))) {
    Get.to(const DatepickerScreen(), transition: Transition.downToUp)?.then((date) {
      if (date is DateTime) {
        homeController.setSearchDatatoFields(
          recentSearchModel: recentSearch,
          date: date,
        );
      }
    });
  } else {
    homeController.setSearchDatatoFields(
      recentSearchModel: recentSearch,
      date: route.createdAt?.toDate(),
    );
  }},
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: ShapeDecoration(
            shape: RoundedRectangleBorder(
              side: BorderSide(
                width: 1,
                color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200,
              ),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.location_on, size: 18, color: AppThemeData.primary300),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                route.pickUpAddress ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                                  fontSize: 16,
                                  fontFamily: AppThemeData.medium,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Icon(Icons.location_on, size: 18, color: Colors.red),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                route.dropAddress ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                                  fontSize: 16,
                                  fontFamily: AppThemeData.medium,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
        //           InkWell(
        //            onTap: () {
        //   print('printing this route ${route.toJson()}');
        //   print('printing this as ${RecentSearchModel.fromJson(route.toJson()).toJson()}');
        //   // final HomeController homeController = Get.find<HomeController>();
        
        //   final recentSearch = RecentSearc hModel.fromJson(route.toJson());
         
        //   if (route.createdAt != null && r oute.createdAt!.toDate().isBefore(DateTime.now().subtract(const Duration(days: 1)))) {
        //     Get.to(const DatepickerScreen( ), transition: Transition.downToUp)?.then((date) {
        // if (date is DateTime) { 
        //   homeController.setSearchDatatoFi elds(
        //     recentSearchModel: recentSearc h,
        //     date: date,
        //   );
        // }
        //     });
        //   } else {
        //     homeController.setSearchDatatoFields(
        // recentSearchModel: recentSearch,
        // date: route.createdAt?.toDate(),
        //     );
        //   }
        // },
        
        //             child: Container(
        //               padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        //               decoration: BoxDecoration(
        //                 color: AppThemeData.primary300,
        //                 borderRadius: BorderRadius.circular(20),
        //               ),
        //               child: Text(
        //                 "Use".tr,
        //                 style: TextStyle(
        //                   color: Colors.white,
        //                   fontFamily: AppThemeData.medium,
        //                 ),
        //               ),
        //             ),
        //           ),
             
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
