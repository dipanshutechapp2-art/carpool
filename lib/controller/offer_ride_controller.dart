import 'package:get/get.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/constant/send_notification.dart';
import 'package:poolmate/model/offer_ride_model.dart';
import 'package:poolmate/model/user_model.dart';
import 'package:poolmate/utils/fire_store_utils.dart';

class OfferedRideController extends GetxController {
  RxList<OfferedRideModel> offeredRides = <OfferedRideModel>[].obs;
  RxList<OfferedRideModel> offeredRidesbyDriver = <OfferedRideModel>[].obs;
  RxBool isLoading = true.obs;
 dynamic userModel;
  @override
  void onInit() {
    super.onInit();
    fetchOfferedRides();
    fetchDriverOfferedRides();
  }

  Future<void> fetchOfferedRides() async {
    try {
      isLoading.value = true;
      List<OfferedRideModel> rides = await FireStoreUtils.getOfferedRidesToUser(); // <- Call to fetch all rides
      offeredRides.assignAll(rides);
    } catch (e) {
      print('Error fetching offered rides: $e');
      Get.snackbar(
        'Error',
        'Failed to load offered rides. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isLoading.value = false;
    }
  }
  //get driver offered rides
 Future<void> fetchDriverOfferedRides() async {
  print("🔍 Starting fetchDriverOfferedRides...");
  isLoading.value = true;

  try {
    // Get the current user ID
    dynamic userId = await FireStoreUtils.getCurrentUid();
    print("👤 Current user ID (driver): $userId");

    // Fetch rides offered by the current driver
    List<OfferedRideModel> rides = await FireStoreUtils.getOfferedRidesByDriver(userId);

    // Debug: Print number of rides
    print("✅ Total offered rides fetched for driver [$userId]: ${rides.length}");

    // Debug: Print full ride data
    for (int i = 0; i < rides.length; i++) {
      print("🛣️ Ride [$i]: ${rides[i].toJson()}");
    }

    // Assign to observable list
    offeredRidesbyDriver.assignAll(rides);

    print("🎯 Offered rides successfully assigned to controller.");
  } catch (e, stackTrace) {
    print("❌ Error fetching driver offered rides: $e");
    print("🧵 StackTrace: $stackTrace");

    Get.snackbar(
      'Error',
      'Failed to load offered rides. Please try again.',
      snackPosition: SnackPosition.BOTTOM,
    );
  } finally {
    isLoading.value = false;
    print("📦 fetchDriverOfferedRides complete. Loading: ${isLoading.value}");
  }
}
Future<void> updateRideStatus(String offeredRideId, String status) async {
  try {
    print('Updating status to: $status');
    final result = await FireStoreUtils.updateOfferedRideStatus(offeredRideId, status);

    if (result) {
      final index = offeredRides.indexWhere((ride) => ride.id == offeredRideId);
      if (index != -1) {
        final updatedRide = offeredRides[index];
        updatedRide.status = status;
        offeredRides[index] = updatedRide;
        offeredRides.refresh();
      }

      // Fetch current user
      dynamic userId = await FireStoreUtils.getCurrentUid();
      UserModel? fetchedUser = await FireStoreUtils.getUserProfile(userId);
      if (fetchedUser != null) {
        userModel = fetchedUser;
      }

      // Determine notification type
      String notificationType = (status == "rejected")
          ? Constant.ride_rejected
          : Constant.ride_offered;

      // Send notification
      await SendNotification.sendOneNotification(
        token: userModel.fcmToken.toString(),
        type: notificationType,
        payload: {
          'offeredRideId': offeredRideId,
          'type': notificationType,
        },
      );

      Get.snackbar(
        'Success',
        'Ride status updated successfully',
        snackPosition: SnackPosition.BOTTOM,
      );
    } else {
      Get.snackbar(
        'Error',
        'Failed to update ride status. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  } catch (e) {
    print('Error updating ride status: $e');
    Get.snackbar(
      'Error',
      'Failed to update ride status. Please try again.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }
}

  Future<void> deleteOfferedRide(String offeredRideId) async {
    try {
      final result = await FireStoreUtils.deleteOfferedRide(offeredRideId);

      if (result) {
        offeredRides.removeWhere((ride) => ride.id == offeredRideId);
        Get.snackbar('Success', 'Ride deleted successfully', snackPosition: SnackPosition.BOTTOM);
      } else {
        Get.snackbar('Error', 'Failed to delete ride. Please try again.', snackPosition: SnackPosition.BOTTOM);
      }
    } catch (e) {
      print('Error deleting ride: $e');
      Get.snackbar('Error', 'Failed to delete ride. Please try again.', snackPosition: SnackPosition.BOTTOM);
    }
  }
}
