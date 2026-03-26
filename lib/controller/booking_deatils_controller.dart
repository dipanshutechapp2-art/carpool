// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:get/get.dart';
// import 'package:poolmate/app/home_screen/booking_success_screen.dart';
// import 'package:poolmate/constant/collection_name.dart';
// import 'package:poolmate/constant/send_notification.dart';
// import 'package:poolmate/constant/show_toast_dialog.dart';
// import 'package:poolmate/controller/home_controller.dart';
// import 'package:poolmate/model/booking_model.dart';
// import 'package:poolmate/model/stop_over_model.dart';
// import 'package:poolmate/model/user_model.dart';
// import 'package:poolmate/utils/fire_store_utils.dart';
// import 'package:poolmate/constant/constant.dart';

// class BookingDetailsController extends GetxController {
//   RxBool isLoading = true.obs;

//   @override
// // In your BookingDetailsController's onInit() method:
// @override
// Future<void> onInit() async {
//   super.onInit();
  
//   // Get arguments
//   var arguments = Get.arguments;
  
//   if (arguments != null) {
//     // Check if bookingModel exists in arguments
//     if (arguments['bookingModel'] != null) {
//       bookingModel.value = arguments['bookingModel'];
//       print('BookingModel received: ${bookingModel.value.toJson()}');
//         final createdBy = bookingModel.value.createdBy;
//     if (createdBy != null && createdBy.isNotEmpty) {
//       final publisher = await FireStoreUtils.getUserProfile(createdBy);
//       if (publisher != null) {
//         publisherUserModel.value = publisher;
//       }
//     }
//        // Set isLoading to false after receiving bookingModel
//     } else {
//       print('Error: bookingModel is null in arguments');
//     }
    
//     // Check if stopOverModel exists in arguments
//     if (arguments['stopOverModel'] != null) {
//       stopOverModel.value = arguments['stopOverModel'];
//       print('StopOverModel received: ${stopOverModel.value.toJson()}');
//     } else {
//       print('Error: stopOverModel is null in arguments');
//     }
    
//     // isFromSearch = arguments['isFromSearch'] ?? false;
//     // selectedIndex = arguments['index'] ?? 0;
//   } else {
//     print('Error: No arguments received');
//   }
// }

//   HomeController homeController = Get.put(HomeController());
//   Rx<BookingModel> bookingModel = BookingModel().obs;
//   Rx<StopOverModel> stopOverModel = StopOverModel().obs;
//   Rx<BookedUserModel> bookingUserModel = BookedUserModel().obs;

//   Rx<String> paymentType = "".obs;
//   Rx<UserModel> publisherUserModel = UserModel().obs;
//   Rx<UserModel> userModel = UserModel().obs;

//   getArgument() async {
//   try {
//     final argumentData = Get.arguments;

//     // Safely extract arguments
//     if (argumentData is Map<String, dynamic>) {
//       if (argumentData.containsKey('bookingModel') && argumentData['bookingModel'] != null) {
//         bookingModel.value = argumentData['bookingModel'];
//       }

//       if (argumentData.containsKey('stopOverModel') && argumentData['stopOverModel'] != null) {
//         stopOverModel.value = argumentData['stopOverModel'];
//       }
//     }

//     // Setup Firestore listener only if bookingModel.id is available
//     if (bookingModel.value.id != null && bookingModel.value.id!.isNotEmpty) {
//       FireStoreUtils.fireStore
//           .collection(CollectionName.booking)
//           .doc(bookingModel.value.id)
//           .snapshots()
//           .listen((event) {
//         if (event.data() != null) {
//           bookingModel.value = BookingModel.fromJson(event.data()!);
//         }
//       });
//     }

//     print("Booking Model:");
//     print(bookingModel.value.toJson());

//     // Only fetch booked user if status is onGoing
//     if (bookingModel.value.status == Constant.onGoing) {
//       final bookedUser = await FireStoreUtils.getMyBookingUser(bookingModel.value);
//       if (bookedUser != null) {
//         bookingUserModel.value = bookedUser;
//       }
//     }

//     // Fetch publisher profile if createdBy is available
//     final createdBy = bookingModel.value.createdBy;
//     if (createdBy != null && createdBy.isNotEmpty) {
//       final publisher = await FireStoreUtils.getUserProfile(createdBy);
//       if (publisher != null) {
//         publisherUserModel.value = publisher;
//       }
//     }

//     // Fetch current user profile if UID is valid
//     final currentUid = FireStoreUtils.getCurrentUid();
//     if (currentUid.isNotEmpty) {
//       final currentUser = await FireStoreUtils.getUserProfile(currentUid);
//       if (currentUser != null) {
//         userModel.value = currentUser;
//       }
//     }

//   } catch (e) {
//     print("Error in getArgument: $e");
//   } finally {
//     isLoading.value = false;
//   }
// }

//   bookingPlace() async {
//     if (bookingModel.value.bookedUserId!.contains(FireStoreUtils.getCurrentUid()) == false) {
//       bookingModel.value.bookedUserId!.add(FireStoreUtils.getCurrentUid());
//     }
//     bookingModel.value.bookedSeat = (int.parse(bookingModel.value.bookedSeat.toString()) + int.parse(homeController.numberOfSheet.value.toString())).toString();

//     BookedUserModel bookingUserModel = BookedUserModel();
//     bookingUserModel.id = FireStoreUtils.getCurrentUid();
//     bookingUserModel.bookedSeat = homeController.numberOfSheet.value.toString();
//     bookingUserModel.paymentStatus = false;
//     bookingUserModel.paymentType = paymentType.value;
//     bookingUserModel.stopOver = stopOverModel.value;
//     bookingUserModel.createdAt = Timestamp.now();
//     bookingUserModel.pickupLocation = homeController.pickUpLocation.value;
//     bookingUserModel.dropLocation = homeController.dropLocation.value;
//     bookingUserModel.adminCommission = Constant.adminCommission;
//     bookingUserModel.taxList = Constant.taxList;
//     bookingUserModel.subTotal = (double.parse(stopOverModel.value.price.toString()) * double.parse(homeController.numberOfSheet.value.toString())).toString();

//     ShowToastDialog.showLoader("Please wait..");
//     await FireStoreUtils.setUserBooking(bookingModel.value, bookingUserModel);
//     await SendNotification.sendOneNotification(type: Constant.booking_confirmed, token: publisherUserModel.value.fcmToken.toString(), payload: {});

//     await FireStoreUtils.setBooking(bookingModel.value).then((value) {
//       ShowToastDialog.closeLoader();
//       Get.off(const BookingSuccessScreen());
//       clearData();
//     });
//   }

//   clearData() {
//     homeController.pickUpLocationController.value.clear();
//     homeController.dropLocationController.value.clear();
//   }
// }
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import 'package:poolmate/app/home_screen/booking_success_screen.dart';
import 'package:poolmate/constant/collection_name.dart';
import 'package:poolmate/constant/send_notification.dart';
import 'package:poolmate/constant/show_toast_dialog.dart';
import 'package:poolmate/controller/home_controller.dart';
import 'package:poolmate/model/booking_model.dart';
import 'package:poolmate/model/stop_over_model.dart';
import 'package:poolmate/model/user_model.dart';
import 'package:poolmate/utils/fire_store_utils.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/model/map/geometry.dart';

class BookingDetailsController extends GetxController {
  RxBool isLoading = true.obs;

  // Rx initialized with default empty models
  final Rx<BookingModel> bookingModel = BookingModel().obs;
  final Rx<StopOverModel> stopOverModel = StopOverModel().obs;
  Rx<BookedUserModel> bookingUserModel = BookedUserModel().obs;

  Rx<String> paymentType = "".obs;
  Rx<UserModel> publisherUserModel = UserModel().obs;
  Rx<UserModel> userModel = UserModel().obs;

  HomeController homeController = Get.put(HomeController());
  bool isFromAllUserSearch = false; // Flag to track origin

  // Constructor now accepts optional initial data.
  // This is used by GetX to pass data when init is called with arguments.
  BookingDetailsController({
    BookingModel? initialBookingModel,
    StopOverModel? initialStopOverModel,
    bool? fromAllUserSearch,
    Location? initialPickUpLocation,
    Location? initialDropLocation,
  }) {
    // Only set if provided. If not, the Rx defaults will remain.
    if (initialBookingModel != null) {
      bookingModel.value = initialBookingModel;
    }
    if (initialStopOverModel != null) {
      stopOverModel.value = initialStopOverModel;
    }
    if (fromAllUserSearch != null) {
      isFromAllUserSearch = fromAllUserSearch;
    }

    // Set HomeController's locations if provided and from AllUserSearch
    if (isFromAllUserSearch) {
      if (initialPickUpLocation != null) {
        homeController.pickUpLocation.value = initialPickUpLocation;
      }
      if (initialDropLocation != null) {
        homeController.dropLocation.value = initialDropLocation;
      }
    }
  }

  @override
  void onInit() {
    super.onInit();
    // No longer relying on Get.arguments inside onInit directly,
    // as constructor handles initial data.
    // Now, fetch any additional data or set up listeners.
    fetchAdditionalData();
  }

  Future<void> fetchAdditionalData() async {
    try {
      isLoading.value = true;
      print("BookingDetailsController: fetchAdditionalData started.");
      print("Booking Model current state: ${bookingModel.value.toJson()}");
      print("StopOver Model current state: ${stopOverModel.value.toJson()}");
      print("isFromAllUserSearch: $isFromAllUserSearch");
      print("homeController.pickUpLocation: ${homeController.pickUpLocation.value.toJson()}");
      print("homeController.dropLocation: ${homeController.dropLocation.value.toJson()}");


      // CRITICAL CHECK: Ensure essential data is available.
      // If bookingModel.id is empty, it means the controller wasn't initialized with valid data.
      if (bookingModel.value.id == null || bookingModel.value.id!.isEmpty) {
        print('Error: BookingModel ID is missing. Cannot fetch further data.');
        isLoading.value = false;
        return; // Exit early if no valid booking ID to work with
      }

      // Setup Firestore listener only if bookingModel.id is available
      FireStoreUtils.fireStore
          .collection(CollectionName.booking)
          .doc(bookingModel.value.id)
          .snapshots()
          .listen((event) {
        if (event.data() != null) {
          final updatedBookingModel = BookingModel.fromJson(event.data()!);
          if (bookingModel.value != updatedBookingModel) {
            bookingModel.value = updatedBookingModel;
            print('BookingModel updated from Firestore listener: ${bookingModel.value.toJson()}');
          }
        }
      });

      // Fetch other related data (booked user, publisher, current user)
      if (bookingModel.value.status == Constant.onGoing) {
        final bookedUser = await FireStoreUtils.getMyBookingUser(bookingModel.value);
        if (bookedUser != null) {
          bookingUserModel.value = bookedUser;
          // print('Booked user model set: ${bookedUserModel.value.toJson()}');
        }
      }

      final createdBy = bookingModel.value.createdBy;
      if (createdBy != null && createdBy.isNotEmpty) {
        final publisher = await FireStoreUtils.getUserProfile(createdBy);
        if (publisher != null) {
          publisherUserModel.value = publisher;
          print('Publisher user model set: ${publisherUserModel.value.toJson()}');
        }
      }

      final currentUid = FireStoreUtils.getCurrentUid();
      if (currentUid.isNotEmpty) {
        final currentUser = await FireStoreUtils.getUserProfile(currentUid);
        if (currentUser != null) {
          userModel.value = currentUser;
          print('Current user model set: ${userModel.value.toJson()}');
        }
      }

    } catch (e) {
      print("Error in fetchAdditionalData: $e");
    } finally {
      isLoading.value = false; // Always set to false when data loading is complete or failed
    }
  }

  bookingPlace() async {
    // ... (rest of your bookingPlace method remains the same)
    if (bookingModel.value.bookedUserId == null) {
      bookingModel.value.bookedUserId = [];
    }

    if (bookingModel.value.bookedUserId!.contains(FireStoreUtils.getCurrentUid()) == false) {
      bookingModel.value.bookedUserId!.add(FireStoreUtils.getCurrentUid());
    }
    bookingModel.value.bookedSeat = (int.parse(bookingModel.value.bookedSeat ?? "0") + int.parse(homeController.numberOfSheet.value.toString())).toString();

    BookedUserModel bookingUserModel = BookedUserModel();
    bookingUserModel.id = FireStoreUtils.getCurrentUid();
    bookingUserModel.bookedSeat = homeController.numberOfSheet.value.toString();
    bookingUserModel.paymentStatus = false;
    bookingUserModel.paymentType = paymentType.value;
    bookingUserModel.stopOver = stopOverModel.value;
    bookingUserModel.createdAt = Timestamp.now();
    bookingUserModel.pickupLocation = homeController.pickUpLocation.value;
    bookingUserModel.dropLocation = homeController.dropLocation.value;
    bookingUserModel.adminCommission = Constant.adminCommission;
    bookingUserModel.taxList = Constant.taxList;
    bookingUserModel.subTotal = (double.parse(stopOverModel.value.price ?? "0.0") * double.parse(homeController.numberOfSheet.value.toString())).toString();

    ShowToastDialog.showLoader("Please wait..");
    await FireStoreUtils.setUserBooking(bookingModel.value, bookingUserModel);
    await SendNotification.sendOneNotification(type: Constant.booking_confirmed, token: publisherUserModel.value.fcmToken?.toString() ?? "", payload: {});

    await FireStoreUtils.setBooking(bookingModel.value).then((value) {
      ShowToastDialog.closeLoader();
      Get.off(const BookingSuccessScreen());
    }).catchError((error) {
      ShowToastDialog.closeLoader();
      ShowToastDialog.showToast("Error booking ride: $error");
    });
   } }
