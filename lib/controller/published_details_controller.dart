import 'package:geocoding/geocoding.dart';
import 'package:get/get.dart';
import 'package:poolmate/constant/collection_name.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/constant/send_notification.dart';
import 'package:poolmate/constant/show_toast_dialog.dart';
import 'package:poolmate/model/booking_model.dart';
import 'package:poolmate/model/map/city_list_model.dart';
import 'package:poolmate/model/review_model.dart';
import 'package:poolmate/model/user_model.dart';
import 'package:poolmate/utils/fire_store_utils.dart';
import 'dart:async';
import 'package:geolocator/geolocator.dart';

class PublishedDetailsController extends GetxController {
  @override
  void onInit() {
    getArgument();
    super.onInit();
  }

  // @override
  // void onClose() {
  //   // Clean up by stopping location tracking when controller is closed
  //   stopLocationTracking();
  //   super.onClose();
  // }

  Rx<BookingModel> bookingModel = BookingModel().obs;
  RxList<BookedUserModel> bookingUserList = <BookedUserModel>[].obs;

  RxList<CityModel> stopOver = <CityModel>[].obs;
  Rx<UserModel> publisherUserModel = UserModel().obs;

  // New variables for location tracking
  var isTrackingLocation = false.obs;
  StreamSubscription<Position>? positionStream;
  final locationSettings = LocationSettings(
    accuracy: LocationAccuracy.high,
    distanceFilter: 10, // Update location if driver moves 10 meters
  );

  getArgument() async {
    dynamic argumentData = Get.arguments;
    if (argumentData != null) {
      bookingModel.value = argumentData['bookingModel'];
    }

    getUserData();

    FireStoreUtils.fireStore.collection(CollectionName.booking).doc(bookingModel.value.id).snapshots().listen(
      (event) {
        stopOver.clear();
        if (event.data() != null) {
          bookingModel.value = BookingModel.fromJson(event.data()!);
          stopOver.add(bookingModel.value.pickupLocation!);
          stopOver.addAll(bookingModel.value.stopOver!);
          stopOver.add(bookingModel.value.dropLocation!);
        }
      },
    );

    FireStoreUtils.fireStore.collection(CollectionName.booking).doc(bookingModel.value.id).collection("bookedUser").snapshots().listen((value) {
      bookingUserList.clear();
      for (var element in value.docs) {
        BookedUserModel documentModel = BookedUserModel.fromJson(element.data());
        bookingUserList.add(documentModel);
      }
    });
    print("Booking User modle id: ${bookingModel.value.id}");
    await FireStoreUtils.getUserProfile(bookingModel.value.createdBy.toString()).then((value) {
      publisherUserModel.value = value!;
    });
  }

  // Method to start location tracking
  Future<void> startLocationTracking() async {
    try {
      // Check location permissions
      bool serviceEnabled;
      LocationPermission permission;

      // Test if location services are enabled
      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        ShowToastDialog.showToast("Location services are disabled. Please enable them.");
        return;
      }

      // Check if we have permission to access location
      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          ShowToastDialog.showToast("Location permissions are denied");
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        ShowToastDialog.showToast("Location permissions are permanently denied. Please enable in settings.");
        return;
      }

      // Get initial position and update in Firestore
      Position initialPosition = await Geolocator.getCurrentPosition();
      updateDriverLocation(initialPosition);

      // Start listening to position updates
      isTrackingLocation.value = true;
      positionStream = Geolocator.getPositionStream(locationSettings: locationSettings).listen((Position position) {
        updateDriverLocation(position);
      });

      ShowToastDialog.showToast("Location tracking started");
    } catch (e) {
      ShowToastDialog.showToast("Error starting location tracking: ${e.toString()}");
    }
  }

  // Method to stop location tracking
  void stopLocationTracking() {
    if (positionStream != null) {
      positionStream!.cancel();
      positionStream = null;
      isTrackingLocation.value = false;
      ShowToastDialog.showToast("Location tracking stopped");
    }
  }

  // Method to update driver location in Firestore
  Future<void> updateDriverLocation(Position position) async {
    try {
      Map<String, dynamic> locationData = {
        'latitude': position.latitude,
        'longitude': position.longitude,
        'heading': position.heading,
        'speed': position.speed,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      };

      // Update location in the booking document
      await FireStoreUtils.fireStore.collection(CollectionName.booking).doc(bookingModel.value.id).update({
        'driverLocation': locationData,
        'isDriverLocationSharing': true,
      });
    } catch (e) {
      print("Error updating location: ${e.toString()}");
    }
  }

  Future<void> changeStatus(CityModel cityModel, int index) async {
    if (cityModel.isArrived != true) {
      ShowToastDialog.showLoader("Please wait");

      cityModel.isArrived = true;

      // Start of trip logic
      if (index == 0) {
        bookingModel.value.status = Constant.onGoing;
        await startLocationTracking(); // Start location tracking
      }

      // End of trip logic
      if (index == stopOver.length - 1) {
        bookingModel.value.status = Constant.completed;
        bookingModel.value.isDriverLocationSharing = false;
        stopLocationTracking(); // Stop location tracking
      }

      // Update stopOver list
      stopOver.removeAt(index);
      stopOver.insert(index, cityModel);
      if (index > 0 && index < stopOver.length - 1) {
        stopOver.removeAt(0);
        stopOver.removeAt(stopOver.length - 1);
        bookingModel.value.stopOver = stopOver;
      }

      await FireStoreUtils.setBooking(bookingModel.value);
      ShowToastDialog.closeLoader();

      // Determine the next city to notify
      CityModel nextStationCity;
      if (index == 0 || index == stopOver.length - 1) {
        nextStationCity = stopOver[index];
      } else {
        nextStationCity = stopOver[index + 1];
      }

      // Notify relevant users
      bookingUserList.forEach(
        (element) async {
          bool isSame = await checkSameCity(
            nextStationCity.geometry!.location!.lat!,
            nextStationCity.geometry!.location!.lng!,
            element.stopOver!.startLocation!.lat!,
            element.stopOver!.startLocation!.lng!,
          );
          if (isSame) {
            await FireStoreUtils.getUserProfile(element.id.toString()).then((value) async {
              if (value != null) {
                UserModel userModel = value;
                await SendNotification.sendOneNotification(
                  token: userModel.fcmToken.toString(),
                  type: Constant.ride_arrive,
                  payload: {},
                );
              }
            });
          }
        },
      );
    }
  }

  publishRide() async {
    ShowToastDialog.showLoader("Please wait");
    if (bookingUserList.isEmpty) {
      await FireStoreUtils.setBooking(bookingModel.value).then((value) {
        ShowToastDialog.closeLoader();
        Get.back(result: true);
      });
    } else {
      bookingUserList.forEach(
        (element) async {
          BookedUserModel bookingUserModel = element;
          UserModel? userModel;

          await FireStoreUtils.getUserProfile(bookingUserModel.id.toString()).then((value) {
            userModel = value!;
          });

          await FireStoreUtils.setCancelledUserBooking(bookingModel.value, bookingUserModel);
          await FireStoreUtils.removeUserBooking(bookingModel.value, bookingUserModel);

          await SendNotification.sendChatNotification(
              token: userModel!.fcmToken ?? "",
              title: publisherUserModel.value.fullName().toString(),
              body: "We regret to inform you that your booking with us has been cancelled.",
              payload: {});
        },
      );
      bookingModel.value.bookedSeat = "0";
      bookingModel.value.bookedUserId!.clear();

      await FireStoreUtils.setBooking(bookingModel.value).then((value) {
        ShowToastDialog.closeLoader();
        Get.back(result: true);
      });
    }
  }

  deleteRide() async {
    ShowToastDialog.showLoader("Please wait");
    if (bookingUserList.isEmpty) {
      await FireStoreUtils.deleteBooking(bookingModel.value).then(
        (value) {
          ShowToastDialog.closeLoader();
          Get.back(result: true);
          Get.back(result: true);
        },
      );
    } else {
      bookingUserList.forEach(
        (element) async {
          BookedUserModel bookingUserModel = element;
          UserModel? userModel;

          await FireStoreUtils.getUserProfile(bookingUserModel.id.toString()).then((value) {
            userModel = value!;
          });

          await FireStoreUtils.setCancelledUserBooking(bookingModel.value, bookingUserModel);
          await FireStoreUtils.removeUserBooking(bookingModel.value, bookingUserModel);
          await SendNotification.sendChatNotification(
              token: userModel!.fcmToken ?? "",
              title: publisherUserModel.value.fullName().toString(),
              body: "We regret to inform you that your booking with us has been cancelled.",
              payload: {});
        },
      );

      await FireStoreUtils.fireStore.collection(CollectionName.booking).doc("bookedUser").delete();
      await FireStoreUtils.fireStore.collection(CollectionName.booking).doc("cancelledUser").delete();

      await FireStoreUtils.deleteBooking(bookingModel.value).then(
        (value) {
          ShowToastDialog.closeLoader();
          Get.back(result: true);
          Get.back(result: true);
        },
      );
    }
  }

  // ======== NEW METHOD FOR CANCELING THE RIDE ========
  Future<void> cancelRide() async {
    try {
      // Stop location tracking if the ride was already ongoing
      if (bookingModel.value.status == Constant.onGoing) {
        stopLocationTracking();
        bookingModel.value.isDriverLocationSharing = false;
      }

      // Update the ride status to 'canceled'
      bookingModel.value.status = Constant.canceled;

      // Notify all booked passengers about the cancellation
      if (bookingUserList.isNotEmpty) {
        for (var element in bookingUserList) {
          BookedUserModel bookingUserModel = element;
          UserModel? userModel = await FireStoreUtils.getUserProfile(bookingUserModel.id.toString());

          if (userModel != null) {
            // Move user from 'bookedUser' to 'cancelledUser' subcollection
            await FireStoreUtils.setCancelledUserBooking(bookingModel.value, bookingUserModel);
            await FireStoreUtils.removeUserBooking(bookingModel.value, bookingUserModel);

            // Send notification to the passenger
            await SendNotification.sendChatNotification(
                token: userModel.fcmToken ?? "",
                title: "Ride Canceled".tr,
                body: "Unfortunately, your driver has canceled the ride.".tr,
                payload: {"bookingId": bookingModel.value.id ?? ''});
          }
        }
        // Reset booked seats info on the main ride document
        bookingModel.value.bookedSeat = "0";
        bookingModel.value.bookedUserId!.clear();
      }

      // Update the main booking document with the new 'canceled' status
      await FireStoreUtils.setBooking(bookingModel.value);
      ShowToastDialog.closeLoader();

      ShowToastDialog.showToast("Ride Canceled");
      // Navigate back to the previous screen
      Get.back(result: true); // Closes the confirmation dialog
      Get.back(result: true); // Closes the ride details screen
    } catch (e) {
      ShowToastDialog.closeLoader();
      ShowToastDialog.showToast("Error canceling ride: ${e.toString()}");
    }
  }
  // =======================================================

  Rx<ReviewModel> reviewModel = ReviewModel().obs;
  Rx<UserModel> userModel = UserModel().obs;
  getReview() async {
    await FireStoreUtils.getReview(bookingId: bookingModel.value.id ?? "", senderId: userModel.value.id ?? '').then((value) {
      if (value != null) {
        reviewModel.value = value;
      }
    });
  }

  getUserData() async {
    await FireStoreUtils.getUserProfile(bookingModel.value.createdBy.toString()).then((value) {
      publisherUserModel.value = value!;
    });
  }

  double calculateAmount(BookedUserModel bookingUserModel) {
    RxString taxAmount = "0.0".obs;
    if (bookingUserModel.taxList != null) {
      for (var element in bookingUserModel.taxList!) {
        taxAmount.value =
            (double.parse(taxAmount.value) + Constant().calculateTax(amount: bookingUserModel.subTotal.toString(), taxModel: element))
                .toStringAsFixed(Constant.currencyModel!.decimalDigits!);
      }
    }
    return (double.parse(bookingUserModel.subTotal.toString())) + double.parse(taxAmount.value);
  }

  Future<bool> checkSameCity(double lat1, double lon1, double lat2, double lon2) async {
    bool isSame = false;
    try {
      // Get the placemarks for the first location
      List<Placemark> placemarks1 = await placemarkFromCoordinates(lat1, lon1);
      // Get the placemarks for the second location
      List<Placemark> placemarks2 = await placemarkFromCoordinates(lat2, lon2);

      if (placemarks1.isNotEmpty && placemarks2.isNotEmpty) {
        String city1 = placemarks1[0].locality ?? '';
        String city2 = placemarks2[0].locality ?? '';

        if (city1.isNotEmpty && city2.isNotEmpty) {
          if (city1 == city2) {
            isSame = true;
          } else {
            isSame = false;
          }
        } else {
          isSame = false;
        }
      } else {
        isSame = false;
      }
    } catch (e) {
      isSame = false;
    }
    return isSame;
  }
}