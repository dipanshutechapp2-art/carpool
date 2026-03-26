import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:poolmate/app/home_screen/home_screen.dart';
import 'package:poolmate/constant/collection_name.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/constant/show_toast_dialog.dart';
import 'package:poolmate/controller/home_controller.dart';
import 'package:poolmate/model/map/geometry.dart';
import 'package:poolmate/model/prefredRouteModel.dart';
import 'package:poolmate/utils/fire_store_utils.dart';

class PreferredRoutesController extends GetxController {
  RxList<PreferredRouteModel> preferredRoutes = <PreferredRouteModel>[].obs;
  RxBool isLoading = true.obs;

  @override
  void onInit() {
    super.onInit();
    getPreferredRoutes();
  }

  Future<void> getPreferredRoutes() async {
    isLoading.value = true;
    try {
      List<PreferredRouteModel>? routes = await FireStoreUtils.getPreferredRoutes();
      if (routes != null) {
        preferredRoutes.value = routes;
      }
    } catch (e) {
      print("Error fetching preferred routes: $e");
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> removePreferredRoute(String id) async {
    try {
      await FirebaseFirestore.instance.collection(CollectionName.preferredRoutes).doc(id).delete();
      preferredRoutes.removeWhere((route) => route.id == id);
      ShowToastDialog.showToast("Route removed from preferred routes");
    } catch (e) {
      ShowToastDialog.showToast("Failed to remove route: ${e.toString()}");
      print("Error removing preferred route: $e");
    }
  }

  void usePreferredRoute(PreferredRouteModel route) {
    try {
      // Find or create HomeController
      HomeController homeController;
      try {
        homeController = Get.find<HomeController>();
      } catch (e) {
        homeController = Get.put(HomeController());
      }
      
      // Set the pickup and drop-off locations
      homeController.pickUpLocationController.value.text = route.pickUpAddress ?? '';
      homeController.dropLocationController.value.text = route.dropAddress ?? '';
      
      // Set the location coordinates
      homeController.pickUpLocation.value = Location(
        lat: route.pickUpLocation?.lat ?? 0.0,
        lng: route.pickUpLocation?.lng ?? 0.0,
      );
      
      homeController.dropLocation.value = Location(
        lat: route.pickUpLocation?.lat ?? 0.0,
        lng: route.pickUpLocation?.lng ?? 0.0,
      );
      
      // Navigate back to the home screen
      Get.back();
      
      // Optionally show a toast message
      ShowToastDialog.showToast("Route set as current search");
    } catch (e) {
      ShowToastDialog.showToast("Error setting route: ${e.toString()}");
      print("Error using preferred route: $e");
    }
  }
}