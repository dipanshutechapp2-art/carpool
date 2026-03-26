import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as google;
import 'package:google_maps_place_picker_mb/google_maps_place_picker.dart';
import 'package:poolmate/app/add_your_ride/map_view_screen.dart';
import 'package:poolmate/app/add_your_ride/step_two_stop_over_screen.dart';
import 'package:poolmate/app/travel_preference/travel_preference_screen.dart';
import 'package:poolmate/app/verification_screen/verification_screen.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/controller/add_your_ride_controller.dart';
import 'package:poolmate/model/map/city_list_model.dart';
import 'package:poolmate/model/map/direction_api_model.dart';
import 'package:poolmate/model/map/geometry.dart';
import 'package:poolmate/model/map/place_picker_model.dart';
import 'package:poolmate/model/stop_over_model.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:poolmate/themes/round_button_fill.dart';
import 'package:poolmate/utils/dark_theme_provider.dart';
import 'package:poolmate/widgets/google_map_search_place.dart';
import 'package:provider/provider.dart';
import 'package:timelines_plus/timelines_plus.dart';
// NOTE: Since the full model definition for Routes is not provided, 
// we assume it comes from 'package:poolmate/model/map/routes_model.dart' 
// and contains the necessary 'legs' and 'summary' properties.

class StepOneRoutesScreen extends StatelessWidget {
  const StepOneRoutesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    
    // Ensure the controller is initialized or found
    return GetX<AddYourRideController>(
      init: AddYourRideController(),
      builder: (controller) {
        return Scaffold(
          backgroundColor: themeChange.getThem() ? AppThemeData.grey800 : AppThemeData.grey100, // Background color fix
          appBar: AppBar(
            backgroundColor: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
            centerTitle: false,
            titleSpacing: 0,
            leading: InkWell(
              onTap: () {
                Get.back();
              },
              child: Icon(
                Icons.chevron_left_outlined,
                color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
              ),
            ),
            title: Text(
              "Select Your Route".tr,
              style: TextStyle(
                color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                fontFamily: AppThemeData.semiBold,
                fontSize: 16,
              ),
            ),
            elevation: 0,
          ),
          body: Column(
            children: [
              // Map View
              Expanded(
                child: Obx(() {
                  return google.GoogleMap(
                    onMapCreated: controller.setMapController,
                    polylines: controller.polylines,
                    // Ensure the map background style is tolerable in dark mode
                    // The theme of the map itself is often controlled by map styles/theme settings in controller, 
                    // but the container boundary ensures good visual integration.
                    initialCameraPosition: google.CameraPosition(
                      target: google.LatLng(
                        controller.pickUpLocation.value.geometry!.location!.lat!,
                        controller.pickUpLocation.value.geometry!.location!.lng!,
                      ),
                      zoom: 10,
                    ),
                  );
                }),
              ),
              
              // Route Selection List
              Expanded(
                child: Container( // Wrap ListView in a container for styling
                  color: themeChange.getThem() ? AppThemeData.grey800 : AppThemeData.grey100, // Ensure list background matches scaffold
                  child: ListView.builder(
                    itemCount: controller.routes.length,
                    itemBuilder: (context, index) {
                      Routes route = controller.routes[index];
                      return Obx(
                        () => Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                          child: InkWell(
                            onTap: () => controller.selectRoute(index),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "${route.legs!.first.duration!.text.toString()} - ${route.legs!.first.steps!.any((step) => step.htmlInstructions!.contains('Toll road') || step.htmlInstructions!.contains('Toll plaza')) ? "Tolls" : "No Tolls"}",
                                        style: TextStyle(
                                          color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900, 
                                          fontFamily: AppThemeData.bold, 
                                          fontSize: 16
                                        ),
                                      ),
                                      Text(
                                        "${route.legs!.first.distance!.text.toString()} - ${route.summary.toString()}",
                                        style: TextStyle(
                                          color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600, 
                                          fontFamily: AppThemeData.regular, 
                                          fontSize: 12
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Radio(
                                  value: index,
                                  groupValue: controller.selectedRouteIndex.value,
                                  activeColor: AppThemeData.primary300,
                                  onChanged: (value) {
                                    controller.selectedRouteIndex.value = value!;
                                  },
                                )
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              
              // Next Button
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: RoundedButtonFill(
                  title: "Next".tr,
                  color: AppThemeData.primary300,
                  textColor: AppThemeData.grey50,
                  onPress: () {
                    // Print coordinates
                    print("Pickup Latitude: ${controller.pickUpLocation.value.geometry!.location!.lat}");
                    print("Pickup Longitude: ${controller.pickUpLocation.value.geometry!.location!.lng}");
                    print("Drop Latitude: ${controller.dropLocation.value.geometry!.location!.lat}");
                    print("Drop Longitude: ${controller.dropLocation.value.geometry!.location!.lng}");

                    // Call function
                    controller.getPopularCity(
                      controller.pickUpLocation.value.geometry!.location!.lat!,
                      controller.pickUpLocation.value.geometry!.location!.lng!,
                      controller.dropLocation.value.geometry!.location!.lat!,
                      controller.dropLocation.value.geometry!.location!.lng!,
                    );

                    // Print route details
                    final distance = controller.routes[controller.selectedRouteIndex.value].legs!.first.distance!.value!;
                    final duration = controller.routes[controller.selectedRouteIndex.value].legs!.first.duration!.text!;

                    controller.distance.value = distance;
                    controller.estimatedTime.value = duration;

                    print("Distance (in meters): $distance");
                    print("Estimated Time: $duration");

                    // Navigate
                    Get.to(const StepTwoStopOverScreen());
                  },
                ),
              ),
            ],
          ),
        );
      }
    );
  }
}

class CombinedRideRouteScreen extends StatelessWidget {
  const CombinedRideRouteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    return GetX(
      init: AddYourRideController(),
      builder: (controller) {
        return Scaffold(
          appBar: AppBar(
            backgroundColor: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
            centerTitle: false,
            titleSpacing: 0,
            leading: InkWell(
              onTap: () {
                Get.back();
              },
              child: Icon(
                Icons.chevron_left_outlined,
                color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
              ),
            ),
            title: Text(
              "Ride Route & Stopovers".tr,
              style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800, fontFamily: AppThemeData.semiBold, fontSize: 16),
            ),
            elevation: 0,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(4.0),
              child: Container(
                color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200,
                height: 4.0,
              ),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                Text(
                  "Select Your Route".tr,
                  style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900, fontFamily: AppThemeData.bold, fontSize: 20),
                ),
                const SizedBox(height: 20),
                // Map View and Route Selection (from StepOneRoutesScreen)
                Container(
                  height: Get.height * 0.4, // Adjust height as needed
                  decoration: BoxDecoration(
                    border: Border.all(color: AppThemeData.grey300),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Obx(() {
                      return google.GoogleMap(
                        onMapCreated: controller.setMapController,
                        polylines: controller.polylines,
                        initialCameraPosition: google.CameraPosition(
                          target: google.LatLng(controller.pickUpLocation.value.geometry!.location!.lat!, controller.pickUpLocation.value.geometry!.location!.lng!),
                          zoom: 10,
                        ),
                        // markers: Set<google.Marker>.of(controller.),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 10),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(), // Important for nested list views
                  itemCount: controller.routes.length,
                  itemBuilder: (context, index) {
                    Routes route = controller.routes[index];
                    return Obx(
                      () => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: InkWell(
                          onTap: () => controller.selectRoute(index),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "${route.legs!.first.duration!.text.toString()} - ${route.legs!.first.steps!.any((step) => step.htmlInstructions!.contains('Toll road') || step.htmlInstructions!.contains('Toll plaza')) ? "Tolls" : "No Tolls"}",
                                      style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900, fontFamily: AppThemeData.bold, fontSize: 16),
                                    ),
                                    Text(
                                      "${route.legs!.first.distance!.text.toString()} - ${route.summary.toString()}",
                                      style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600, fontFamily: AppThemeData.regular, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              Radio(
                                value: index,
                                groupValue: controller.selectedRouteIndex.value,
                                activeColor: AppThemeData.primary300,
                                onChanged: (value) {
                                  controller.selectedRouteIndex.value = value!;
                                },
                              )
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 30),
                Divider(color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200),
                const SizedBox(height: 20),

                // Add Stopover Section (from StepTwoStopOverScreen)
                Text(
                  "Add Stopovers".tr,
                  style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900, fontFamily: AppThemeData.bold, fontSize: 20),
                ),
                const SizedBox(height: 20),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: controller.cityList.length,
                  itemBuilder: (context, index) {
                    CityModel cityModel = controller.cityList[index];
                    return Obx(
                      () => GestureDetector(
                        onTap: () {
                          if (controller.selectedCityList.where((p0) => p0.name == cityModel.name).isNotEmpty) {
                            controller.selectedCityList.remove(cityModel);
                          } else {
                            controller.selectedCityList.add(cityModel);
                          }
                        },
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    cityModel.name.toString(),
                                    style: TextStyle(
                                        color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800, fontFamily: AppThemeData.bold, fontSize: 14),
                                  ),
                                ),
                                Checkbox(
                                  activeColor: AppThemeData.primary300,
                                  value: controller.selectedCityList.where((p0) => p0.name == cityModel.name).isNotEmpty,
                                  onChanged: (val) {
                                    if (controller.selectedCityList.where((p0) => p0.name == cityModel.name).isNotEmpty) {
                                      controller.selectedCityList.remove(cityModel);
                                    } else {
                                      controller.selectedCityList.add(cityModel);
                                    }
                                  },
                                )
                              ],
                            ),
                            const Divider(),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                InkWell(
                  onTap: () {
                    Get.to(const GoogleMapSearchPlacesApi())!.then((value) async {
                      if (value != null) {
                        PlaceDetailsModel placeDetailsModel = value;
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => PlacePicker(
                              apiKey: 'AIzaSyDqPIbaiGa0QfKFCaHTxMEixVroDmfUsq4', // Make sure this API key is valid
                              onPlacePicked: (result) {
                                Get.back();
                                CityModel cityModel = CityModel();
                                cityModel.name = placeDetailsModel.result!.formattedAddress;
                                cityModel.geometry = Geometry(location: Location.fromJson(result.geometry!.location.toJson()));
                                cityModel.placeId = result.placeId;
                                controller.cityList.add(cityModel);
                              },
                              initialPosition: google.LatLng(placeDetailsModel.result!.geometry!.location!.lat!, placeDetailsModel.result!.geometry!.location!.lng!),
                              useCurrentLocation: false,
                              selectInitialPosition: true,
                              usePinPointingSearch: true,
                              usePlaceDetailSearch: true,
                              zoomGesturesEnabled: true,
                              zoomControlsEnabled: true,
                              resizeToAvoidBottomInset: false,
                            ),
                          ),
                        );
                      }
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      "Add Custom City".tr,
                      textAlign: TextAlign.start,
                      style: TextStyle(color: AppThemeData.primary300, fontFamily: AppThemeData.bold, fontSize: 14),
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                Divider(color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200),
                const SizedBox(height: 20),

                // Stopover Details Section (from StepThreeStopOverDetailsScreen)
                Text(
                  "Stopover Details".tr,
                  style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900, fontFamily: AppThemeData.bold, fontSize: 20),
                ),
                const SizedBox(height: 20),
                Obx(() {
                  if (controller.allSelectedCityList.isEmpty) {
                    return Center(
                      child: Text(
                        "No stopovers selected. Add cities above to see details.".tr,
                        style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600),
                        textAlign: TextAlign.center,
                      ),
                    );
                  }
                  return Timeline.tileBuilder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    theme: TimelineThemeData(
                      nodePosition: 0,
                    ),
                    builder: TimelineTileBuilder.connected(
                      contentsAlign: ContentsAlign.basic,
                      indicatorBuilder: (context, index) {
                        return Container(
                          width: 8,
                          height: 8,
                          decoration: ShapeDecoration(
                            color: index == 0
                                ? AppThemeData.warning100
                                : controller.allSelectedCityList.length - 1 == index
                                    ? AppThemeData.success100
                                    : AppThemeData.grey100,
                            shape: const OvalBorder(),
                            shadows: [
                              BoxShadow(
                                color: index == 0
                                    ? AppThemeData.warning300
                                    : controller.allSelectedCityList.length - 1 == index
                                        ? AppThemeData.success400
                                        : AppThemeData.grey300,
                                blurRadius: 0,
                                offset: const Offset(0, 0),
                                spreadRadius: 2,
                              )
                            ],
                          ),
                        );
                      },
                      connectorBuilder: (context, index, connectorType) {
                        return const DashedLineConnector(
                          color: AppThemeData.grey300,
                          gap: 2,
                        );
                      },
                      contentsBuilder: (context, index) {
                        CityModel cityModel = controller.allSelectedCityList[index];
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          child: Row(
                            children: [
                              Expanded(
                                child: Constant.getCityName(
                                  themeChange,
                                  cityModel.geometry!.location!,
                                  style: index == 0
                                      ? TextStyle(color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800, fontFamily: AppThemeData.regular, fontSize: 12)
                                      : index == controller.allSelectedCityList.length - 1
                                          ? TextStyle(color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800, fontFamily: AppThemeData.regular, fontSize: 12)
                                          : TextStyle(color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800, fontFamily: AppThemeData.bold, fontSize: 14),
                                ),
                              ),
                              index == 0 || index == controller.allSelectedCityList.length - 1
                                  ? const SizedBox()
                                  : InkWell(
                                      onTap: () async {
                                        int newIndex = controller.selectedCityList.indexWhere((p0) => p0.placeId == cityModel.placeId);
                                        if (newIndex != -1) { // Ensure the city is in the selected list
                                            await Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (context) => PlacePicker(
                                                  apiKey: 'AIzaSyDqPIbaiGa0QfKFCaHTxMEixVroDmfUsq4', // Ensure this API key is valid
                                                  onPlacePicked: (result) {
                                                    Get.back();

                                                    CityModel newCityModel = CityModel(
                                                      name: result.formattedAddress.toString(),
                                                      placeId: result.placeId.toString(),
                                                      geometry: Geometry(location: Location.fromJson(result.geometry!.location.toJson())),
                                                    );
                                                    controller.selectedCityList.removeAt(newIndex);
                                                    controller.selectedCityList.insert(newIndex, newCityModel);
                                                    controller.wayPointFilter(); // Recalculate waypoints
                                                  },
                                                  initialPosition: google.LatLng(cityModel.geometry!.location!.lat!, cityModel.geometry!.location!.lng!),
                                                  useCurrentLocation: false,
                                                  selectInitialPosition: true,
                                                  usePinPointingSearch: true,
                                                  usePlaceDetailSearch: true,
                                                  zoomGesturesEnabled: true,
                                                  zoomControlsEnabled: true,
                                                  resizeToAvoidBottomInset: false,
                                                ),
                                              ),
                                            );
                                        }
                                      },
                                      child: const Icon(Icons.chevron_right_outlined))
                            ],
                          ),
                        );
                      },
                      itemCount: controller.allSelectedCityList.length,
                    ),
                  );
                }),
                InkWell(
                  onTap: () {
                    Get.to(const MapViewScreen());
                  },
                  child: Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Text(
                            "View Full Map".tr,
                            textAlign: TextAlign.start,
                            style: TextStyle(
                                decoration: TextDecoration.underline,
                                decorationColor: AppThemeData.primary300,
                                color: AppThemeData.primary300,
                                fontFamily: AppThemeData.bold,
                                fontSize: 14),
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_outlined,
                        color: AppThemeData.primary300,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
          bottomNavigationBar: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: RoundedButtonFill(
              title: "Next: Set Ride Settings".tr,
              color: AppThemeData.primary300,
              textColor: AppThemeData.grey50,
              onPress: () {
                // Ensure all necessary calculations are done before proceeding
                controller.calculatePrice(); // Calculate price based on selected route and stops
                controller.wayPointFilter(); // Update waypoints if any changes
                Get.to(const CombinedRideSettingsPriceScreen());
              },
            ),
          ),
        );
      },
    );
  }
}


class CombinedRideSettingsPriceScreen extends StatelessWidget {
  const CombinedRideSettingsPriceScreen({super.key});

  // Reused bottom sheet function for luggage
  changeLuggageBuildBottomSheet(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(30),
        ),
      ),
      clipBehavior: Clip.antiAliasWithSaveLayer,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.50,
        minChildSize: 0.50,
        maxChildSize: 0.92,
        expand: false,
        builder: (context, scrollController) {
          final themeChange = Provider.of<DarkThemeProvider>(context);
          return GetX(
              init: AddYourRideController(),
              builder: (controller) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 15),
                              child: Text(
                                "Select a Luggage allowed".tr,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 16, fontFamily: AppThemeData.bold),
                              ),
                            ),
                          ),
                          InkWell(
                              onTap: () {
                                Get.back();
                              },
                              child: const Icon(Icons.close))
                        ],
                      ),
                      const SizedBox(
                        height: 10,
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            InkWell(
                              onTap: () {
                                controller.luggageAllowed.value = 1;
                              },
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          "1 Carry on bag".tr,
                                          textAlign: TextAlign.start,
                                          style:
                                              TextStyle(fontSize: 16, color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800, fontFamily: AppThemeData.medium),
                                        ),
                                      ),
                                      Obx(() => Radio( // Wrapped Radio with Obx
                                        value: 1,
                                        groupValue: controller.luggageAllowed.value,
                                        activeColor: AppThemeData.primary300,
                                        onChanged: (value) {
                                          controller.luggageAllowed.value = value!;
                                        },
                                      )),
                                    ],
                                  ),
                                  const Divider(),
                                ],
                              ),
                            ),
                            InkWell(
                              onTap: () {
                                controller.luggageAllowed.value = 2;
                              },
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          "2 Carry on bag".tr,
                                          textAlign: TextAlign.start,
                                          style:
                                              TextStyle(fontSize: 16, color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800, fontFamily: AppThemeData.medium),
                                        ),
                                      ),
                                      Obx(() => Radio( // Wrapped Radio with Obx
                                        value: 2,
                                        groupValue: controller.luggageAllowed.value,
                                        activeColor: AppThemeData.primary300,
                                        onChanged: (value) {
                                          controller.luggageAllowed.value = value!;
                                        },
                                      )),
                                    ],
                                  ),
                                  const Divider(),
                                ],
                              ),
                            ),
                            InkWell(
                              onTap: () {
                                controller.luggageAllowed.value = 3;
                              },
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          "3 Carry on bag".tr,
                                          textAlign: TextAlign.start,
                                          style:
                                              TextStyle(fontSize: 16, color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800, fontFamily: AppThemeData.medium),
                                        ),
                                      ),
                                      Obx(() => Radio( // Wrapped Radio with Obx
                                        value: 3,
                                        groupValue: controller.luggageAllowed.value,
                                        activeColor: AppThemeData.primary300,
                                        onChanged: (value) {
                                          controller.luggageAllowed.value = value!;
                                        },
                                      )),
                                    ],
                                  ),
                                  const Divider(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  RoundedButtonFill(
                    title: "Select".tr,
                    color: AppThemeData.primary300,
                    textColor: AppThemeData.grey50,
                    onPress: () {
                      // This press logic was originally for vehicle selection, not directly relevant for luggage.
                      // We should just pop the sheet for luggage.
                      Get.back();
                    },
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                ],
              ),
            );
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    return GetX(
      init: AddYourRideController(),
      builder: (controller) {
        return Scaffold(
          appBar: AppBar(
            backgroundColor: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
            centerTitle: false,
            titleSpacing: 0,
            leading: InkWell(
              onTap: () {
                Get.back();
              },
              child: Icon(
                Icons.chevron_left_outlined,
                color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
              ),
            ),
            title: Text(
              "Ride Settings & Price".tr,
              style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800, fontFamily: AppThemeData.semiBold, fontSize: 16),
            ),
            elevation: 0,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(4.0),
              child: Container(
                color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200,
                height: 4.0,
              ),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                // How many passengers (from StepFourPassengerTakeScreen)
                Text(
                  "How many passengers can you take?".tr,
                  style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900, fontFamily: AppThemeData.bold, fontSize: 20),
                ),
                const SizedBox(height: 30),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    InkWell(
                      onTap: () {
                        if (controller.numberOfSheet.value != 1) {
                          controller.numberOfSheet.value -= 1;
                        }
                      },
                      child: Container(
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppThemeData.primary300)),
                        child: Padding(
                          padding: const EdgeInsets.all(4.0),
                          child: Icon(Icons.remove, color: AppThemeData.primary300),
                        ),
                      ),
                    ),
                    const SizedBox(width: 30),
                    Text(
                      "0${controller.numberOfSheet.value}",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                        fontSize: 62,
                        fontFamily: AppThemeData.bold,
                      ),
                    ),
                    const SizedBox(width: 30),
                    InkWell(
                      onTap: () {
                        if (controller.numberOfSheet.value < 8) {
                          controller.numberOfSheet.value += 1;
                        }
                      },
                      child: Container(
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppThemeData.primary300)),
                        child: Padding(
                          padding: const EdgeInsets.all(4.0),
                          child: Icon(
                            Icons.add,
                            color: AppThemeData.primary300,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Divider(),
                ),
                Text(
                  "Passenger Options".tr,
                  style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900, fontFamily: AppThemeData.medium, fontSize: 16),
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: () {
                    controller.twoPassengerMaxInBack.value = !controller.twoPassengerMaxInBack.value;
                  },
                  child: Row(
                    children: [
                      SvgPicture.asset("assets/icons/ic_two_passanger.svg"),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "2 Passengers Max in Back Seat".tr,
                          style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800, fontFamily: AppThemeData.bold, fontSize: 14),
                        ),
                      ),
                      Obx(() => Checkbox(
                        activeColor: AppThemeData.primary300,
                        value: controller.twoPassengerMaxInBack.value,
                        onChanged: (val) {
                          controller.twoPassengerMaxInBack.value = val!;
                        },
                      )),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: () {
                    controller.womenOnly.value = !controller.womenOnly.value;
                  },
                  child: Row(
                    children: [
                      SvgPicture.asset("assets/icons/ic_women_only.svg"),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "Women Only".tr,
                          style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800, fontFamily: AppThemeData.bold, fontSize: 14),
                        ),
                      ),
                      Obx(() => Checkbox(
                        activeColor: AppThemeData.primary300,
                        value: controller.womenOnly.value,
                        onChanged: (val) {
                          controller.womenOnly.value = val!;
                        },
                      )),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
                Divider(color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200),
                const SizedBox(height: 20),

                // Set your price per seats (from StepFivePriceScreen)
                Text(
                  "Set your price per seats".tr,
                  style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900, fontFamily: AppThemeData.bold, fontSize: 20),
                ),
                const SizedBox(height: 30),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    InkWell(
                      onTap: () {
                        if (controller.price.value >= Constant.getMinusPercentageAmount(controller.recommendedPrice.value.toString())) {
                          controller.changePriceVariant(false);
                        }
                      },
                      child: Container(
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppThemeData.primary300)),
                        child: Padding(
                          padding: const EdgeInsets.all(4.0),
                          child: Icon(Icons.remove, color: AppThemeData.primary300),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Obx(() => Text(
                      Constant.amountShow(amount: controller.price.value.toString()),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                        fontSize: 32,
                        fontFamily: AppThemeData.bold,
                      ),
                    )),
                    const SizedBox(width: 10),
                    InkWell(
                      onTap: () {
                        if (controller.price.value <= Constant.getPlusPercentageAmount(controller.recommendedPrice.value.toString())) {
                          controller.changePriceVariant(true);
                        }
                      },
                      child: Container(
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppThemeData.primary300)),
                        child: Padding(
                          padding: const EdgeInsets.all(4.0),
                          child: Icon(
                            Icons.add,
                            color: AppThemeData.primary300,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 40),
                Center(
                  child: Column(
                    children: [
                      Obx(() => Text(
                        "Recommended Price per seat: ${Constant.amountShow(amount: controller.recommendedPrice.value.toString())}".tr,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900, fontFamily: AppThemeData.regular, fontSize: 14),
                      )),
                      const SizedBox(height: 5),
                      Obx(() => Text(
                        "Total Distance: ${Constant.distanceCalculate(controller.distance.value.toString())} ${Constant.distanceType}".tr,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900, fontFamily: AppThemeData.regular, fontSize: 14),
                      )),
                      const SizedBox(height: 5),
                      Obx(() => Text(
                        "Price per ${Constant.distanceType} : ${Constant.amountShow(amount: controller.selectedUserVehicle.value.vehicleType!.perKmCharges.toString())}".tr,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900, fontFamily: AppThemeData.regular, fontSize: 14),
                      )),
                    ],
                  ),
                ),
                const SizedBox(height: 40),

                // Stopover prices (from StepSixStopOverPriceScreen, integrated here directly)
                if (controller.stopOverList.isNotEmpty) ...[
                  Divider(color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200),
                  const SizedBox(height: 20),
                  Text(
                    "Edit price per seat for Stopovers".tr,
                    style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900, fontFamily: AppThemeData.bold, fontSize: 20),
                  ),
                  const SizedBox(height: 20),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: controller.stopOverList.length,
                    itemBuilder: (context, index) {
                      StopOverModel legs = controller.stopOverList[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              flex: 2,
                              child: Timeline.tileBuilder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                theme: TimelineThemeData(
                                  nodePosition: 0,
                                ),
                                builder: TimelineTileBuilder.connected(
                                  contentsAlign: ContentsAlign.basic,
                                  indicatorBuilder: (context, i) {
                                    return Container(
                                      width: 8,
                                      height: 8,
                                      decoration: const ShapeDecoration(
                                        color: Color(0xFFF5F7F8),
                                        shape: OvalBorder(),
                                        shadows: [
                                          BoxShadow(
                                            color: Color(0xFFC1CED6),
                                            blurRadius: 0,
                                            offset: Offset(0, 0),
                                            spreadRadius: 2,
                                          )
                                        ],
                                      ),
                                    );
                                  },
                                  contentsBuilder: (context, i) {
                                    return i == 0
                                        ? Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                            child: Constant.getCityName(themeChange, Location(lat: legs.startLocation!.lat!, lng: legs.startLocation!.lng!)),
                                          )
                                        : Padding(
                                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                            child: Constant.getCityName(themeChange, Location(lat: legs.endLocation!.lat!, lng: legs.endLocation!.lng!)),
                                          );
                                  },
                                  connectorBuilder: (context, i, connectorType) {
                                    return const DashedLineConnector(
                                      color: AppThemeData.grey300,
                                      gap: 2,
                                    );
                                  },
                                  itemCount: 2,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 1,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    "${Constant.distanceCalculate(legs.distance!.value.toString())} ${Constant.distanceType} ".tr,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900, fontFamily: AppThemeData.bold, fontSize: 14),
                                  ),
                                  const SizedBox(height: 5),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      InkWell(
                                        onTap: () {
                                          if (double.parse(legs.price.toString()) >= Constant.getMinusPercentageAmount(legs.recommendedPrice.toString())) {
                                            controller.changeStopOverPrice(index, false);
                                          }
                                        },
                                        child: Container(
                                          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppThemeData.primary300)),
                                          child: Icon(Icons.remove, color: AppThemeData.primary300),
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                      Obx(() => Text(
                                        Constant.amountShow(amount: controller.stopOverList[index].price), // Observe individual price
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                                          fontFamily: AppThemeData.bold,
                                        ),
                                      )),
                                      const SizedBox(width: 5),
                                      InkWell(
                                        onTap: () {
                                          if (double.parse(legs.price.toString()) <= Constant.getPlusPercentageAmount(legs.recommendedPrice.toString())) {
                                            controller.changeStopOverPrice(index, true);
                                          }
                                        },
                                        child: Container(
                                          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppThemeData.primary300)),
                                          child: Icon(
                                            Icons.add,
                                            color: AppThemeData.primary300,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],

                const SizedBox(height: 20),
                Divider(color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200),
                const SizedBox(height: 20),

                // Other options (Luggage, Preferences, Verification from StepFivePriceScreen)
                InkWell(
                  onTap: () {
                    changeLuggageBuildBottomSheet(context);
                  },
                  child: Row(
                    children: [
                      SvgPicture.asset("assets/icons/ic_luggage.svg"),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          "Luggage allowed".tr,
                          textAlign: TextAlign.start,
                          style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700, fontFamily: AppThemeData.medium, fontSize: 14),
                        ),
                      ),
                      Obx(() => Text(
                        "${controller.luggageAllowed.value} Carry on bag".tr,
                        textAlign: TextAlign.start,
                        style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600, fontFamily: AppThemeData.medium, fontSize: 14),
                      )),
                      const SizedBox(width: 5),
                      const Icon(Icons.chevron_right_outlined)
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(),
                ),
                InkWell(
                  onTap: () {
                    Get.to(const TravelPreferenceScreen())!.then((value) {
                      controller.getUserData();
                    });
                  },
                  child: Row(
                    children: [
                      SvgPicture.asset("assets/icons/ic_preferences.svg"),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          "Preferences".tr,
                          textAlign: TextAlign.start,
                          style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700, fontFamily: AppThemeData.medium, fontSize: 14),
                        ),
                      ),
                      Text(
                        "Change".tr,
                        textAlign: TextAlign.start,
                        style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600, fontFamily: AppThemeData.medium, fontSize: 14),
                      ),
                      const SizedBox(width: 5),
                      const Icon(Icons.chevron_right_outlined)
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(),
                ),
                InkWell(
                  onTap: () {
                    Get.to(const VerificationScreen())!.then((value) {
                      controller.getUserData();
                    });
                  },
                  child: Row(
                    children: [
                      Obx(() => SvgPicture.asset(
                        "assets/icons/ic_shield.svg",
                        color: controller.userModel.value.isVerify == false ? AppThemeData.warning400 : AppThemeData.success400,
                      )),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Obx(() => Text(
                          controller.userModel.value.isVerify == true ? "Account Verified".tr : "Account not Verify".tr,
                          textAlign: TextAlign.start,
                          style: TextStyle(
                              color: controller.userModel.value.isVerify == false ? AppThemeData.warning400 : AppThemeData.success400,
                              fontFamily: AppThemeData.medium,
                              fontSize: 14),
                        )),
                      ),
                      Obx(() => Text(
                        controller.userModel.value.isVerify == true ? "Verified".tr : "Verify".tr,
                        textAlign: TextAlign.start,
                        style: TextStyle(
                            color: controller.userModel.value.isVerify == true ? AppThemeData.success400 : AppThemeData.warning400,
                            fontFamily: AppThemeData.medium,
                            fontSize: 14),
                      )),
                      const SizedBox(width: 5),
                      Obx(() => controller.userModel.value.isVerify == true
                          ? const SizedBox()
                          : Icon(
                              Icons.chevron_right_outlined,
                              color: controller.userModel.value.isVerify == false ? AppThemeData.warning400 : AppThemeData.warning400,
                            ))
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
          bottomNavigationBar: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Obx(() => RoundedButtonFill(
                  title: controller.isLoading.value ? "Processing...".tr : "Publish Ride".tr,
                  color: AppThemeData.primary300,
                  textColor: AppThemeData.grey50,
                  onPress: controller.isLoading.value
                      ? () {}
                      : () {
                          controller.publishRide();
                        },
                )),
          ),
        );
      },
    );
  }
}