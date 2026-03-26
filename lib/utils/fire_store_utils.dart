// fire_store_utils.dart
import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:poolmate/constant/collection_name.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/constant/show_toast_dialog.dart';
import 'package:poolmate/model/admin_commission.dart';
import 'package:poolmate/model/booking_model.dart';
import 'package:poolmate/model/currency_model.dart';
import 'package:poolmate/model/document_model.dart';
import 'package:poolmate/model/language_model.dart';
import 'package:poolmate/model/notification_model.dart';
import 'package:poolmate/model/offer_ride_model.dart';
import 'package:poolmate/model/on_boarding_model.dart';
import 'package:poolmate/model/payment_method_model.dart';
import 'package:poolmate/model/prefredRouteModel.dart';
import 'package:poolmate/model/published_model.dart'; // Ensure this is imported for PublishedRideModel
import 'package:poolmate/model/recent_search_model.dart';
import 'package:poolmate/model/referral_model.dart';
import 'package:poolmate/model/report_model.dart';
import 'package:poolmate/model/review_model.dart';
import 'package:poolmate/model/subscription_model.dart';
import 'package:poolmate/model/tax_model.dart';
import 'package:poolmate/model/user_model.dart';
import 'package:poolmate/model/user_verification_model.dart';
import 'package:poolmate/model/vehicle_brand_model.dart';
import 'package:poolmate/model/vehicle_information_model.dart';
import 'package:poolmate/model/vehicle_model.dart';
import 'package:poolmate/model/vehicle_type_model.dart';
import 'package:poolmate/model/wallet_transaction_model.dart';
import 'package:poolmate/model/withdraw_method_model.dart';
import 'package:poolmate/model/withdraw_model.dart';
import 'package:poolmate/themes/app_them_data.dart';

class FireStoreUtils {
  static FirebaseFirestore fireStore = FirebaseFirestore.instance;
  static const String commentsCollection = 'userComments';


  static String getCurrentUid() {
    return FirebaseAuth.instance.currentUser!.uid;
  }

  static Future<bool> isLogin() async {
    bool isLogin = false;
    if (FirebaseAuth.instance.currentUser != null) {
      isLogin = await userExistOrNot(FirebaseAuth.instance.currentUser!.uid);
    } else {
      isLogin = false;
    }
    return isLogin;
  }

  static Future<bool> userExistOrNot(String uid) async {
    bool isExist = false;

    await fireStore.collection(CollectionName.users).doc(uid).get().then(
      (value) {
        if (value.exists) {
          isExist = true;
        } else {
          isExist = false;
        }
      },
    ).catchError((error) {
      log("Failed to check user exist: $error");
      isExist = false;
    });
    return isExist;
  }

  static Future<List<OnBoardingModel>> getOnBoardingList() async {
    List<OnBoardingModel> onBoardingModel = [];
    await fireStore.collection(CollectionName.onBoarding).get().then((value) {
      print("OnBoardingList : ${value.docs.length}");
      for (var element in value.docs) {
        OnBoardingModel documentModel = OnBoardingModel.fromJson(element.data());
        onBoardingModel.add(documentModel);
      }
    }).catchError((error) {
      log(error.toString());
    });
    return onBoardingModel;
  }

  Future<List<TaxModel>?> getTaxList() async {
    List<TaxModel> taxList = [];

    await fireStore.collection(CollectionName.tax).where('country', isEqualTo: Constant.country).where('enable', isEqualTo: true).get().then((value) {
      for (var element in value.docs) {
        TaxModel taxModel = TaxModel.fromJson(element.data());
        taxList.add(taxModel);
      }
    }).catchError((error) {
      log(error.toString());
    });
    return taxList;
  }

  static Future<bool?> checkReferralCodeValidOrNot(String referralCode) async {
    bool? isExit;
    try {
      await fireStore.collection(CollectionName.referral).where("referralCode", isEqualTo: referralCode).get().then((value) {
        if (value.size > 0) {
          isExit = true;
        } else {
          isExit = false;
        }
      });
    } catch (e, s) {
      log('FireStoreUtils.firebaseCreateNewUser $e $s');
      return false;
    }
    return isExit;
  }
//location sharing
// Add this improved location update method to your FireStoreUtils class

static Future<void> updateLiveLocation({
  required String bookingId,
  required double latitude,
  required double longitude,
}) async {
  try {
    // First check if the booking document exists
    final bookingDoc = await fireStore
        .collection(CollectionName.booking)
        .doc(bookingId)
        .get();

    if (!bookingDoc.exists) {
      log('Warning: Booking document does not exist: $bookingId');
      return; // Exit early if the booking doesn't exist
    }

    // If the booking exists, update the live location
    await fireStore
        .collection(CollectionName.booking)
        .doc(bookingId)
        .collection('live_location')
        .doc(getCurrentUid())
        .set({
          'lat': latitude,
          'lng': longitude,
          'updatedAt': FieldValue.serverTimestamp(),
        });
  } catch (e) {
    log('Failed to update live location: $e');
  }
}

// Add a safe method to check if a booking exists
static Future<bool> doesBookingExist(String bookingId) async {
  try {
    final docSnapshot = await fireStore
        .collection(CollectionName.booking)
        .doc(bookingId)
        .get();

    return docSnapshot.exists;
  } catch (e) {
    log('Error checking if booking exists: $e');
    return false;
  }
}

// Enhanced method to get booking by ID with error handling
static Future<BookingModel?> getBookingById(String bookingId) async {
  try {
    final docSnapshot = await fireStore
        .collection(CollectionName.booking)
        .doc(bookingId)
        .get();

    if (docSnapshot.exists) {
      return BookingModel.fromJson(docSnapshot.data()!);
    } else {
      log('Booking not found: $bookingId');
      return null;
    }
  } catch (e) {
    log('Error fetching booking: $e');
    return null;
  }
}


static Future<void> removeLiveLocation(String bookingId) async {
  try {
    await fireStore
        .collection(CollectionName.booking)
        .doc(bookingId)
        .collection('live_location')
        .doc(getCurrentUid())
        .delete();
  } catch (e) {
    log('Failed to remove live location: $e');
  }
}
//get subscription
static Future<List<SubscriptionModel>> getUserSubscriptions() async {
  List<SubscriptionModel> subscriptions = [];

  try {
    final snapshot = await fireStore
        .collection(CollectionName.subscription)
        .where('userId', isEqualTo: getCurrentUid())
        .orderBy('startDate', descending: true)
        .get();

    for (var doc in snapshot.docs) {
      subscriptions.add(SubscriptionModel.fromJson(doc.data()));
    }
  } catch (e) {
    log('Error fetching subscriptions: $e');
  }

  return subscriptions;
}

  static Future<ReferralModel?> getReferralUserByCode(String referralCode) async {
    ReferralModel? referralModel;
    try {
      await fireStore.collection(CollectionName.referral).where("referralCode", isEqualTo: referralCode).get().then((value) {
        referralModel = ReferralModel.fromJson(value.docs.first.data());
      });
    } catch (e, s) {
      log('FireStoreUtils.firebaseCreateNewUser $e $s');
      return null;
    }
    return referralModel;
  }

  static Future<String?> referralAdd(ReferralModel ratingModel) async {
    try {
      await fireStore.collection(CollectionName.referral).doc(ratingModel.id).set(ratingModel.toJson());
    } catch (e, s) {
      log('FireStoreUtils.firebaseCreateNewUser $e $s');
      return null;
    }
    return null;
  }

  static Future<bool> updateUser(UserModel userModel) async {
    bool isUpdate = false;
    await fireStore.collection(CollectionName.users).doc(userModel.id).set(userModel.toJson()).whenComplete(() {
      isUpdate = true;
    }).catchError((error) {
      log("Failed to update user: $error");
      isUpdate = false;
    });
    return isUpdate;
  }

  static Future<UserModel?> getUserProfile(String uuid) async {
    print(uuid);
    UserModel? userModel;
    await fireStore.collection(CollectionName.users).doc(uuid).get().then((value) {
      if (value.exists) {
        userModel = UserModel.fromJson(value.data()!);
      }
      print("UserModel : ${userModel?.toJson()}");
    }).catchError((error) {
      log("Failed to update user: $error");
      userModel = null;
    });
    return userModel;
  }

//get user current profile
 static Future<UserModel?> getCurrentUserProfile() async {
  dynamic uuid = FireStoreUtils.getCurrentUid();
    print(uuid);
    UserModel? userModel;
    await fireStore.collection(CollectionName.users).doc(uuid).get().then((value) {
      if (value.exists) {
        userModel = UserModel.fromJson(value.data()!);
      }
      print("UserModel : ${userModel?.toJson()}");
    }).catchError((error) {
      log("Failed to update user: $error");
      userModel = null;
    });
    return userModel;
  }

  Future<CurrencyModel?> getCurrency() async {
    CurrencyModel? currencyModel;
    await fireStore.collection(CollectionName.currency).where("enable", isEqualTo: true).get().then((value) {
      if (value.docs.isNotEmpty) {
        currencyModel = CurrencyModel.fromJson(value.docs.first.data());
      }
    });
    return currencyModel;
  }

  static Future<List<LanguageModel>?> getLanguage() async {
    List<LanguageModel> languageList = [];

    await fireStore.collection(CollectionName.languages).where("enable", isEqualTo: true).get().then((value) {
      for (var element in value.docs) {
        LanguageModel taxModel = LanguageModel.fromJson(element.data());
        languageList.add(taxModel);
      }
    }).catchError((error) {
      log(error.toString());
    });
    return languageList;
  }

  static Future<List<ReviewModel>?> getRating(String reviewReceivedId) async {
    List<ReviewModel> taxList = [];

    await fireStore.collection(CollectionName.review).where('receiver_id', isEqualTo: reviewReceivedId).orderBy("date", descending: true).get().then((value) {
      for (var element in value.docs) {
        ReviewModel taxModel = ReviewModel.fromJson(element.data());
        taxList.add(taxModel);
      }
    }).catchError((error) {
      log(error.toString());
    });
    return taxList;
  }

  static Future<bool?> deleteUser() async {
    bool? isDelete;
    try {
      await fireStore.collection(CollectionName.users).doc(FireStoreUtils.getCurrentUid()).delete();

      // delete user  from firebase auth
      await FirebaseAuth.instance.currentUser!.delete().then((value) {
        isDelete = true;
      });
    } catch (e, s) {
      log('FireStoreUtils.firebaseCreateNewUser $e $s');
      return false;
    }
    return isDelete;
  }

  getSettings() async {
    await fireStore.collection(CollectionName.settings).doc("global").get().then((value) {
      print("Settings : ${value.data()}");
      if (value.exists) {
        Constant.termsAndConditions = value.data()!["termsAndConditions"];
        Constant.privacyPolicy = value.data()!["privacyPolicy"];
        Constant.appBannerImageDark = value.data()!["appBannerImageDark"];
        Constant.appBannerImageLight = value.data()!["appBannerImageLight"];
        Constant.globalUrl = value.data()!["globalUrl"];
        AppThemeData.primary300 = Color(int.parse(value.data()!["appColor"].replaceFirst("#", "0xff")));
      }
    });

    await fireStore.collection(CollectionName.settings).doc("adminCommission").get().then((value) {
      if (value.data() != null) {
        Constant.adminCommission = AdminCommission.fromJson(value.data()!);
      }
    });

    fireStore.collection(CollectionName.settings).doc("globalKey").snapshots().listen((event) {
      if (event.exists) {
        Constant.mapAPIKey = event.data()!["googleMapKey"];
        Constant.distanceType = event.data()!["distanceType"];
      }
    });

    fireStore.collection(CollectionName.settings).doc("globalValue").snapshots().listen((event) {
      if (event.exists) {
        Constant.priceVariation = event.data()!["priceVariation"];
        Constant.radius = event.data()!["radius"];
        Constant.intervalHoursForPublishNewRide = event.data()!['intervalHoursForPublishNewRide'];
        Constant.minimumAmountToDeposit = event.data()!["minimumAmountToDeposit"];
        Constant.minimumAmountToWithdrawal = event.data()!["minimumAmountToWithdrawal"];
        Constant.verifyBooking = event.data()!["verifyBooking"];
        Constant.verifyPublish = event.data()!["verifyPublish"];
      }
    });

    fireStore.collection(CollectionName.settings).doc("notification_settings").get().then((value) {
      if (value.exists) {
        Constant.senderId = value.data()!["senderId"];
        Constant.jsonNotificationFileURL = value.data()!["serviceJson"];
      }
    });

    await fireStore.collection(CollectionName.settings).doc("referral").get().then((value) {
      if (value.exists) {
        Constant.referralAmount = value.data()!["referralAmount"];
      }
    });

    await fireStore.collection(CollectionName.settings).doc("contact_us").get().then((value) {
      if (value.exists) {
        Constant.supportURL = value.data()!["supportURL"];
      }
    });
  }

  Future<PaymentModel?> getPayment() async {
    PaymentModel? paymentModel;
    await fireStore.collection(CollectionName.settings).doc("payment").get().then((value) {
      paymentModel = PaymentModel.fromJson(value.data()!);
    });
    return paymentModel;
  }

  static Future<bool?> updateUserWallet({required String amount}) async {
    bool isAdded = false;
    await getUserProfile(FireStoreUtils.getCurrentUid()).then((value) async {
      if (value != null) {
        UserModel userModel = value;
        userModel.walletAmount = (double.parse(userModel.walletAmount.toString()) + double.parse(amount)).toString();
        await FireStoreUtils.updateUser(userModel).then((value) {
          isAdded = value;
        });
      }
    });
    return isAdded;
  }

  static Future<bool?> updateOtherUserWallet({required String amount, required String id}) async {
    bool isAdded = false;
    await getUserProfile(id).then((value) async {
      if (value != null) {
        UserModel userModel = value;
        userModel.walletAmount = (double.parse(userModel.walletAmount.toString()) + double.parse(amount)).toString();
        await FireStoreUtils.updateUser(userModel).then((value) {
          isAdded = value;
        });
      }
    });
    return isAdded;
  }

  static Future<bool?> setSearchHistory(RecentSearchModel recentSearchModel) async {
    bool isAdded = false;
    await fireStore.collection(CollectionName.userSearchHistory).doc(recentSearchModel.id).set(recentSearchModel.toJson()).then((value) {
      isAdded = true;
    }).catchError((error) {
      log("Failed to update user: $error");
      isAdded = false;
    });
    return isAdded;
  }

static Future<bool?> addRideRequestPost(RecentSearchModel recentSearchModel) async {
    bool isAdded = false;
    try {
      await fireStore
          .collection(CollectionName.all_ride_request)
          .doc(recentSearchModel.id)
          .set(
            recentSearchModel.toJson(),
            SetOptions(merge: true) // <--- ADD THIS LINE!
          );
      isAdded = true;
      log("Ride request added/updated successfully for ID: ${recentSearchModel.id}");
    } catch (error) {
      log("Failed to add/update ride request: $error");
      isAdded = false;
    }
    return isAdded;
  }


  // NEW: Get Recurring Ride Requests for the current user
  static Future<List<RecentSearchModel>> getMyRecurringRideRequests() async {
    List<RecentSearchModel> requests = [];
    String? uid = getCurrentUid();
    if (uid == null) return requests;

    try {
      QuerySnapshot querySnapshot = await fireStore
          .collection(CollectionName.all_ride_request)
          .where('createdBy', isEqualTo: uid)
          .where('isRecurring', isEqualTo: true)
          .get();

      for (var doc in querySnapshot.docs) {
        try {
          requests.add(RecentSearchModel.fromJson(doc.data() as Map<String, dynamic>));
        } catch (e) {
          log('Error parsing recurring ride request document ${doc.id}: $e');
        }
      }
    } catch (e) {
      log('Error getting my recurring ride requests: $e');
    }
    return requests;
  }

  // NEW: Delete a Recurring Ride Request
  static Future<bool> deleteRideRequest(String requestId) async {
    try {
      await fireStore.collection(CollectionName.all_ride_request).doc(requestId).delete();
      return true;
    } catch (e) {
      log('Error deleting ride request: $e');
      return false;
    }
  }

  // NEW: Update a Recurring Ride Request (for editing)
  static Future<bool> updateRideRequest(RecentSearchModel recentSearchModel) async {
    try {
      await fireStore.collection(CollectionName.all_ride_request).doc(recentSearchModel.id).update(recentSearchModel.toJson());
      return true;
    } catch (e) {
      log('Error updating ride request: $e');
      return false;
    }
  }
  static Future<List<RecentSearchModel>?> getSearchHistory() async {
    List<RecentSearchModel> list = [];

    await fireStore.collection(CollectionName.userSearchHistory).where("userId", isEqualTo: getCurrentUid()).orderBy('createdAt', descending: true).get().then((value) {
      for (var element in value.docs) {
        RecentSearchModel searchModel = RecentSearchModel.fromJson(element.data());
        list.add(searchModel);
      }
    }).catchError((error) {
      log(error.toString());
    });
    return list;
  }
  //all search history of users
   static Future<List<RecentSearchModel>?> getAllSearchHistory() async {
    List<RecentSearchModel> list = [];

    await fireStore
        .collection(CollectionName.userSearchHistory)
        .orderBy('createdAt', descending: true)
        .get()
        .then((value) {
      for (var element in value.docs) {
        RecentSearchModel searchModel = RecentSearchModel.fromJson(element.data());
        list.add(searchModel);
      }
    }).catchError((error) {
      log(error.toString());
    });
    return list;
  }
  //prefred routes
  static Future<bool> addToPreferredRoutes(PreferredRouteModel preferredRouteModel) async {
  bool isAdded = false;
  await fireStore.collection(CollectionName.preferredRoutes).doc(preferredRouteModel.id).set(preferredRouteModel.toJson()).then((value) {
    isAdded = true;
  }).catchError((error) {
    log("Failed to add preferred route: $error");
    isAdded = false;
  });
  return isAdded;
}

static Future<List<PreferredRouteModel>?> getPreferredRoutes() async {
  List<PreferredRouteModel> list = [];

  await fireStore.collection(CollectionName.preferredRoutes).where("userId", isEqualTo: getCurrentUid()).get().then((value) {
    for (var element in value.docs) {
      PreferredRouteModel preferredRouteModel = PreferredRouteModel.fromJson(element.data());
      list.add(preferredRouteModel);
    }
  }).catchError((error) {
    log(error.toString());
  });
  return list;
}

  static Future<List<VehicleBrandModel>?> getVehicleBrand() async {
    List<VehicleBrandModel> list = [];

    await fireStore.collection(CollectionName.vehicleBrand).where("enable", isEqualTo: true).get().then((value) {
      for (var element in value.docs) {
        VehicleBrandModel searchModel = VehicleBrandModel.fromJson(element.data());
        list.add(searchModel);
      }
    }).catchError((error) {
      log(error.toString());
    });
    return list;
  }

  static Future<List<VehicleModel>?> getVehicleModel(String brandId) async {
    List<VehicleModel> list = [];

    await fireStore.collection(CollectionName.vehicleModel).where("brandId", isEqualTo: brandId).where("enable", isEqualTo: true).get().then((value) {
      for (var element in value.docs) {
        VehicleModel searchModel = VehicleModel.fromJson(element.data());
        list.add(searchModel);
      }
    }).catchError((error) {
      log(error.toString());
    });
    return list;
  }

  static Future<List<VehicleTypeModel>?> getVehicleType() async {
    List<VehicleTypeModel> list = [];

    await fireStore.collection(CollectionName.vehicleType).where("enable", isEqualTo: true).get().then((value) {
      for (var element in value.docs) {
        VehicleTypeModel searchModel = VehicleTypeModel.fromJson(element.data());
        list.add(searchModel);
      }
    }).catchError((error) {
      log(error.toString());
    });
    return list;
  }

  static Future<bool?> setUserVehicleInformation(VehicleInformationModel informationModel) async {
    bool isAdded = false;
    await fireStore.collection(CollectionName.userVehicleInformation).doc(informationModel.id).set(informationModel.toJson()).then((value) {
      isAdded = true;
    }).catchError((error) {
      log("Failed to update user: $error");
      isAdded = false;
    });
    return isAdded;
  }

  static Future<bool?> deleteVehicleInformation(VehicleInformationModel informationModel) async {
    bool isAdded = false;
    await fireStore.collection(CollectionName.userVehicleInformation).doc(informationModel.id).delete().then((value) {
      isAdded = true;
    }).catchError((error) {
      log("Failed to update user: $error");
      isAdded = false;
    });
    return isAdded;
  }

  static Future<List<VehicleInformationModel>?> getUserVehicleInformation() async {
    List<VehicleInformationModel> list = [];

    await fireStore.collection(CollectionName.userVehicleInformation).where("userId", isEqualTo: getCurrentUid()).get().then((value) {
      for (var element in value.docs) {
        VehicleInformationModel searchModel = VehicleInformationModel.fromJson(element.data());
        list.add(searchModel);
      }
    }).catchError((error) {
      log(error.toString());
    });
    return list;
  }

  static Future<bool?> setBooking(BookingModel bookingModel) async {
    bool isAdded = false;
    await fireStore.collection(CollectionName.booking).doc(bookingModel.id).set(bookingModel.toJson()).then((value) {
      isAdded = true;
    }).catchError((error) {
      log("Failed to add/update booking: $error");
      isAdded = false;
    });
    return isAdded;
  }

 static Future<bool?> deleteBooking(BookingModel bookingModel) async {
    bool isAdded = false; // Using isAdded as a flag for success/failure
    await fireStore.collection(CollectionName.booking).doc(bookingModel.id).delete().then((value) {
      isAdded = true;
    }).catchError((error) {
      log("Failed to delete booking: $error");
      isAdded = false;
    });
    return isAdded;
  }

static Future<List<BookingModel>?> getPublishes() async {
    List<BookingModel> bookingList = [];
    String? uid = getCurrentUid();
    if (uid == null) return null;

    try {
      QuerySnapshot value = await fireStore
          .collection(CollectionName.booking)
          .where("createdBy", isEqualTo: uid)
          .orderBy("createdAt", descending: true)
          .get();

      for (var element in value.docs) {
        try {
          BookingModel documentModel = BookingModel.fromJson(element.data() as Map<String, dynamic>);
          bookingList.add(documentModel);
        } catch (e) {
          log("Error parsing booking document ${element.id}: $e");
        }
      }
    } catch (error) {
      log("Failed to get publishes: $error");
    }
    return bookingList;
  }
 static Future<List<BookingModel>> getMyRecurringRideOffers() async {
    List<BookingModel> offers = [];
    String? uid = getCurrentUid();
    if (uid == null) return offers;

    try {
      QuerySnapshot querySnapshot = await fireStore
          .collection(CollectionName.booking) // Or CollectionName.publishedRides if you use that
          .where('createdBy', isEqualTo: uid)
          .where('isRecurringRide', isEqualTo: true) 
          .get();

      for (var doc in querySnapshot.docs) {
        try {
          offers.add(BookingModel.fromJson(doc.data() as Map<String, dynamic>));
        } catch (e) {
          log('Error parsing recurring ride offer document ${doc.id}: $e');
        }
      }
    } catch (e) {
      log('Error getting my recurring ride offers: $e');
    }
    return offers;
  }
  static Future<bool> updateBooking(BookingModel bookingModel) async {
    try {
      await fireStore.collection(CollectionName.booking).doc(bookingModel.id).update(bookingModel.toJson());
      return true;
    } catch (e) {
      log('Error updating booking: $e');
      return false;
    }
  }
  static Future<List<BookingModel>?> checkAtivePublishes() async {
    List<BookingModel>? bookingList = [];

    await fireStore
        .collection(CollectionName.booking)
        .where("createdBy", isEqualTo: FireStoreUtils.getCurrentUid())
        .where("status", isNotEqualTo: Constant.completed)
        .where('publish', isEqualTo: true)
        .orderBy("createdAt", descending: true)
        .get()
        .then((value) {
      for (var element in value.docs) {
        log("BookingList :: ${element.id}");
        BookingModel documentModel = BookingModel.fromJson(element.data());
        bookingList.add(documentModel);
      }
    }).catchError((error) {
      log("Failed to update user: $error");
    });
    return bookingList;
  }

  static Future<List<BookingModel>?> getMyBooking() async {
    List<BookingModel>? bookingList = [];
    await fireStore
        .collection(CollectionName.booking)
        .where("bookedUserId", arrayContains: FireStoreUtils.getCurrentUid())
        .orderBy("createdAt", descending: true)
        .get()
        .then((value) {
      for (var element in value.docs) {
        BookingModel documentModel = BookingModel.fromJson(element.data());
        bookingList.add(documentModel);
      }
    }).catchError((error) {
      log("Failed to update user: $error");
    });
    return bookingList;
  }

  static Future<BookingModel?> getMyBookingNyUserId(String id) async {
    BookingModel? bookingList;
    await fireStore.collection(CollectionName.booking).doc(id).get().then((value) {
      if (value.exists) {
        bookingList = BookingModel.fromJson(value.data()!);
      }
    }).catchError((error) {
      log("Failed to update user: $error");
    });
    return bookingList;
  }

  static Future<BookedUserModel?> getMyBookingUser(BookingModel bookingModel) async {
    BookedUserModel? bookingList;
    await fireStore.collection(CollectionName.booking).doc(bookingModel.id).collection("bookedUser").doc(getCurrentUid()).get().then((value) {
      if (value.exists) {
        bookingList = BookedUserModel.fromJson(value.data()!);
      }
    }).catchError((error) {
      log("Failed to update user: $error");
    });
    return bookingList;
  }

  static Future<List<BookedUserModel>?> getMyBookingUserList(BookingModel bookingModel) async {
    List<BookedUserModel>? bookingList = [];
    await fireStore.collection(CollectionName.booking).doc(bookingModel.id).collection("bookedUser").get().then((value) {
      for (var element in value.docs) {
        BookedUserModel documentModel = BookedUserModel.fromJson(element.data());
        bookingList.add(documentModel);
      }
    }).catchError((error) {
      log("Failed to update user: $error");
    });
    return bookingList;
  }

  static Future<bool?> setUserBooking(BookingModel bookingModel, BookedUserModel bookingUserModel) async {
    bool isAdded = false;
    await fireStore.collection(CollectionName.booking).doc(bookingModel.id).collection("bookedUser").doc(bookingUserModel.id).set(bookingUserModel.toJson()).then((value) {
      isAdded = true;
    }).catchError((error) {
      log("Failed to update user: $error");
      isAdded = false;
    });
    return isAdded;
  }

  static Future<bool?> removeUserBooking(BookingModel bookingModel, BookedUserModel bookingUserModel) async {
    bool isAdded = false;
    await fireStore.collection(CollectionName.booking).doc(bookingModel.id).collection("bookedUser").doc(bookingUserModel.id).delete().then((value) {
      isAdded = true;
    }).catchError((error) {
      log("Failed to update user: $error");
      isAdded = false;
    });
    return isAdded;
  }

  static Future<bool?> setCancelledUserBooking(BookingModel bookingModel, BookedUserModel bookingUserModel) async {
    bool isAdded = false;
    await fireStore.collection(CollectionName.booking).doc(bookingModel.id).collection("cancelledUser").doc(bookingUserModel.id).set(bookingUserModel.toJson()).then((value) {
      isAdded = true;
    }).catchError((error) {
      log("Failed to update user: $error");
      isAdded = false;
    });
    return isAdded;
  }

  static Future<List<DocumentModel>> getDocumentList() async {
    List<DocumentModel> documentList = [];
    await fireStore.collection(CollectionName.documents).where('enable', isEqualTo: true).get().then((value) {
      for (var element in value.docs) {
        DocumentModel documentModel = DocumentModel.fromJson(element.data());
        documentList.add(documentModel);
      }
    }).catchError((error) {
      log(error.toString());
    });
    return documentList;
  }

  static Future<UserVerificationModel?> getDocumentOfDriver() async {
    UserVerificationModel? driverDocumentModel;
    await fireStore.collection(CollectionName.userVerification).doc(getCurrentUid()).get().then((value) async {
      if (value.exists) {
        driverDocumentModel = UserVerificationModel.fromJson(value.data()!);
      }
    });
    return driverDocumentModel;
  }

  static Future<bool> uploadDriverDocument(Documents documents) async {
    bool isAdded = false;
    UserVerificationModel driverDocumentModel = UserVerificationModel();
    List<Documents> documentsList = [];
    await fireStore.collection(CollectionName.userVerification).doc(getCurrentUid()).get().then((value) async {
      if (value.exists) {
        UserVerificationModel newDriverDocumentModel = UserVerificationModel.fromJson(value.data()!);
        documentsList = newDriverDocumentModel.documents!;
        var contain = newDriverDocumentModel.documents!.where((element) => element.documentId == documents.documentId);
        if (contain.isEmpty) {
          documentsList.add(documents);

          driverDocumentModel.id = getCurrentUid();
          driverDocumentModel.documents = documentsList;
        } else {
          var index = newDriverDocumentModel.documents!.indexWhere((element) => element.documentId == documents.documentId);

          driverDocumentModel.id = getCurrentUid();
          documentsList.removeAt(index);
          documentsList.insert(index, documents);
          driverDocumentModel.documents = documentsList;
          isAdded = false;
          ShowToastDialog.showToast("Document is under verification");
        }
      } else {
        documentsList.add(documents);
        driverDocumentModel.id = getCurrentUid();
        driverDocumentModel.documents = documentsList;
      }
    });

    await fireStore.collection(CollectionName.userVerification).doc(getCurrentUid()).set(driverDocumentModel.toJson()).then((value) {
      isAdded = true;
    }).catchError((error) {
      isAdded = false;
      log(error.toString());
    });

    return isAdded;
  }

  static Future<bool?> setWalletTransaction(WalletTransactionModel walletTransactionModel) async {
    bool isAdded = false;
    await fireStore.collection(CollectionName.walletTransaction).doc(walletTransactionModel.id).set(walletTransactionModel.toJson()).then((value) {
      isAdded = true;
    }).catchError((error) {
      log("Failed to update user: $error");
      isAdded = false;
    });
    return isAdded;
  }

  static Future<List<WalletTransactionModel>?> getWalletTransaction() async {
    List<WalletTransactionModel> walletTransactionModel = [];

    await fireStore
        .collection(CollectionName.walletTransaction)
        .where('userId', isEqualTo: FireStoreUtils.getCurrentUid())
        .orderBy('createdDate', descending: true)
        .get()
        .then((value) {
      for (var element in value.docs) {
        WalletTransactionModel taxModel = WalletTransactionModel.fromJson(element.data());
        walletTransactionModel.add(taxModel);
      }
    }).catchError((error) {
      log(error.toString());
    });
    return walletTransactionModel;
  }

  static Future<bool?> setReport(ReportModel recentSearchModel) async {
    bool isAdded = false;
    await fireStore.collection(CollectionName.report).doc(recentSearchModel.id).set(recentSearchModel.toJson()).then((value) {
      isAdded = true;
    }).catchError((error) {
      log("Failed to update user: $error");
      isAdded = false;
    });
    return isAdded;
  }

  static Future<NotificationModel?> getNotificationContent(String type) async {
    NotificationModel? notificationModel;
    await fireStore.collection(CollectionName.dynamicNotification).where('type', isEqualTo: type).get().then((value) {
      print("------>");
      if (value.docs.isNotEmpty) {
        print(value.docs.first.data());
        notificationModel = NotificationModel.fromJson(value.docs.first.data());
      } else {
        notificationModel = NotificationModel(id: "", message: "Notification setup is pending", subject: "setup notification", type: "");
      }
    });
    return notificationModel;
  }

  static Future<ReviewModel?> getReview({required String bookingId, required String senderId}) async {
    ReviewModel? reviewModel;
    await fireStore
        .collection(CollectionName.review)
        .where('booking_id', isEqualTo: bookingId)
        .where(
          'sender_id',
          isEqualTo: senderId,
        )
        .get()
        .then((value) {
      if (value.docs.isNotEmpty) {
        reviewModel = ReviewModel.fromJson(value.docs.first.data());
      }
    });
    return reviewModel;
  }

  static Future<ReviewModel?> getReviewByReceiverId({required String bookingId, required String receiverId}) async {
    ReviewModel? reviewModel;
    await fireStore
        .collection(CollectionName.review)
        .where('booking_id', isEqualTo: bookingId)
        .where(
          'receiver_id',
          isEqualTo: receiverId,
        )
        .get()
        .then((value) {
      if (value.docs.isNotEmpty) {
        reviewModel = ReviewModel.fromJson(value.docs.first.data());
      }
    });
    return reviewModel;
  }

  static Future<bool?> setReview(ReviewModel reviewModel) async {
    bool isAdded = false;
    await fireStore.collection(CollectionName.review).doc(reviewModel.id).set(reviewModel.toJson()).then((value) {
      isAdded = true;
    }).catchError((error) {
      log("Failed to update user: $error");
      isAdded = false;
    });
    return isAdded;
  }

  static Future<WithdrawMethodModel?> getWithdrawMethod() async {
    WithdrawMethodModel? withdrawMethodModel;
    await fireStore.collection(CollectionName.withdrawMethod).where("userId", isEqualTo: getCurrentUid()).get().then((value) async {
      if (value.docs.isNotEmpty) {
        withdrawMethodModel = WithdrawMethodModel.fromJson(value.docs.first.data());
      }
    });
    return withdrawMethodModel;
  }

  static Future<WithdrawMethodModel?> setWithdrawMethod(WithdrawMethodModel withdrawMethodModel) async {
    if (withdrawMethodModel.id == null) {
      withdrawMethodModel.id = Constant.getUuid();
      withdrawMethodModel.userId = getCurrentUid();
    }
    await fireStore.collection(CollectionName.withdrawMethod).doc(withdrawMethodModel.id).set(withdrawMethodModel.toJson()).then((value) async {});
    return withdrawMethodModel;
  }

  static Future<bool?> setWithdrawRequest(WithdrawModel withdrawModel) async {
    bool isAdded = false;
    await fireStore.collection(CollectionName.withdrawalHistory).doc(withdrawModel.id).set(withdrawModel.toJson()).then((value) {
      isAdded = true;
    }).catchError((error) {
      log("Failed to update user: $error");
      isAdded = false;
    });
    return isAdded;
  }

  static Future<List<WithdrawModel>?> getWithDrawRequest() async {
    List<WithdrawModel> withdrawalList = [];
    await fireStore.collection(CollectionName.withdrawalHistory).where('userId', isEqualTo: getCurrentUid()).orderBy('createdDate', descending: true).get().then((value) {
      for (var element in value.docs) {
        WithdrawModel documentModel = WithdrawModel.fromJson(element.data());
        withdrawalList.add(documentModel);
      }
    }).catchError((error) {
      log(error.toString());
    });
    return withdrawalList;
  }

  static Future<List<String>> getAdvertiseBannersData() async {
    try {
      final snapshot = await fireStore.collection(CollectionName.settings).doc("AdvertiseBanners").get();
      if (snapshot.exists) {
        final banners = snapshot.data()?['banners'] as List<dynamic>?;
        if (banners != null) {
          final advertiseBannerModel = banners.map((e) => e.toString()).toList();
          return advertiseBannerModel;
        }
      }
    } catch (error, stackTrace) {
      log('Error fetching advertise banners: $error', stackTrace: stackTrace);
    }
    return [];
  }
  //comment
   static Future<bool> addComment({
  required String profileUserId,
  required String commentText,
}) async {
  try {
    final currentUserId = getCurrentUid();
    if (currentUserId == null) {
      log('User not logged in');
      return false;
    }

    // Get current user data (optional if you're not using this directly)
    final currentUserDoc = await fireStore
        .collection('users')
        .doc(currentUserId)
        .get();

    if (!currentUserDoc.exists) {
      log('Current user document does not exist');
      return false;
    }

    // Fetch profile user model
    final userModel = await getUserProfile(profileUserId);
    if (userModel == null) {
      log('User profile not found for ID: $profileUserId');
      return false;
    }

    // Debug print
    print("UserModel fetched: ${userModel.toJson()}");

    // Create comment data
    final commentData = {
      'text': commentText,
      'createdAt': FieldValue.serverTimestamp(),
      'userId': currentUserId,
      'userProfileId': profileUserId,
      'userName': userModel.firstName ?? '',
      'userProfileImage': userModel.profilePic ?? '',
    };

    // Store comment
    await fireStore
        .collection(commentsCollection)
        .doc(profileUserId)
        .collection('comments')
        .add(commentData);

    return true;
  } catch (e) {
    log('Error adding comment: $e');
    return false;
  }
}

  // Get all comments for a user profile
  static Stream<QuerySnapshot> getCommentsStream(String profileUserId) {
    return fireStore
        .collection(commentsCollection)
        .doc(profileUserId)
        .collection('comments')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Delete a comment
  static Future<bool> deleteComment({
    required String profileUserId,
    required String commentId,
  }) async {
    try {
      final currentUserId = getCurrentUid();
      if (currentUserId == null) {
        log('User not logged in');
        return false;
      }

      // Get the comment to check if the current user is the owner
      final commentDoc = await fireStore
          .collection(commentsCollection)
          .doc(profileUserId)
          .collection('comments')
          .doc(commentId)
          .get();

      if (!commentDoc.exists) {
        log('Comment does not exist');
        return false;
      }

      final commentData = commentDoc.data();
      if (commentData == null) {
        log('Comment data is null');
        return false;
      }

      // Only allow delete if current user is the comment owner or the profile owner
      if (commentData['userId'] == currentUserId || profileUserId == currentUserId) {
        await fireStore
            .collection(commentsCollection)
            .doc(profileUserId)
            .collection('comments')
            .doc(commentId)
            .delete();
        return true;
      } else {
        log('User not authorized to delete this comment');
        return false;
      }
    } catch (e) {
      log('Error deleting comment: $e');
      return false;
    }
  }

  // Count comments for a user profile
  static Future<int?> getCommentsCount(String profileUserId) async {
    try {
      final querySnapshot = await fireStore
          .collection(commentsCollection)
          .doc(profileUserId)
          .collection('comments')
          .count()
          .get();

      return querySnapshot.count;
    } catch (e) {
      log('Error counting comments: $e');
      return 0;
    }
  }
  //offre ride functions
static Future<String?> createOfferedRide(OfferedRideModel offeredRideModel) async {
  try {
    print('📍 Step 1: Starting createOfferedRide...');

    // Step 2: Generate document ID if not provided
    if (offeredRideModel.id == null) {
      DocumentReference docRef = fireStore.collection(CollectionName.offeredRide).doc();
      offeredRideModel.id = docRef.id;
      print('🆔 Generated new document ID: ${offeredRideModel.id}');
    } else {
      print('🆔 Using existing document ID: ${offeredRideModel.id}');
    }

    // Step 3: Set creation timestamp if not provided
    if (offeredRideModel.createdAt == null) {
      offeredRideModel.createdAt = Timestamp.now();
      print('📅 Timestamp set to now: ${offeredRideModel.createdAt}');
    } else {
      print('📅 Existing timestamp: ${offeredRideModel.createdAt}');
    }

    // Step 4: Convert to JSON
    final jsonData = offeredRideModel.toJson();
   print('📦 JSON to be saved: ${jsonData.toString()}');


    // Step 5: Save to Firestore
    await fireStore
        .collection(CollectionName.offeredRide)
        .doc(offeredRideModel.id)
        .set(jsonData);

    print('✅ Ride successfully created with ID: ${offeredRideModel.id}');
    return offeredRideModel.id;
  } catch (e, stacktrace) {
    print('❌ Error creating offered ride: $e');
    print('📌 Stacktrace: $stacktrace');
    return null;
  }
}


// Get offered rides by user ID (rides offered to this user)
static Future<List<OfferedRideModel>> getOfferedRidesToUser() async {
  List<OfferedRideModel> offeredRides = [];
  dynamic userId = FireStoreUtils.getCurrentUid();

  try {
    QuerySnapshot snapshot = await fireStore
        .collection(CollectionName.offeredRide)
        .where('userId', isEqualTo: userId)
        .get();

    for (var doc in snapshot.docs) {
      offeredRides.add(OfferedRideModel.fromJson(doc.data() as Map<String, dynamic>));
    }
  } catch (e) {
    log('Error fetching offered rides to user: $e');
  }

  return offeredRides;
}

// Get offered rides by driver ID (rides offered by this driver)
static Future<List<OfferedRideModel>> getOfferedRidesByDriver(String driverId) async {
  print('Fetching offered rides by driver: $driverId');
  List<OfferedRideModel> offeredRides = [];

  try {
    QuerySnapshot snapshot = await fireStore
        .collection(CollectionName.offeredRide)
        .where('driverId', isEqualTo: driverId)
        .get();

    for (var doc in snapshot.docs) {
      offeredRides.add(OfferedRideModel.fromJson(doc.data() as Map<String, dynamic>));
    }
    print('Offered rides by driver $driverId: ${offeredRides.length} found');
  } catch (e) {
    log('Error fetching offered rides by driver: $e');
  }

  return offeredRides;
}

// Get offered rides by ride ID
static Future<List<OfferedRideModel>> getOfferedRidesByRideId(String rideId) async {
  List<OfferedRideModel> offeredRides = [];

  try {
    QuerySnapshot snapshot = await fireStore
        .collection(CollectionName.offeredRide)
        .where('rideId', isEqualTo: rideId)
        .orderBy('createdAt', descending: true)
        .get();

    for (var doc in snapshot.docs) {
      offeredRides.add(OfferedRideModel.fromJson(doc.data() as Map<String, dynamic>));
    }
  } catch (e) {
    log('Error fetching offered rides by ride ID: $e');
  }

  return offeredRides;
}

// Get a specific offered ride by ID
static Future<OfferedRideModel?> getOfferedRideById(String offeredRideId) async {
  try {
    DocumentSnapshot doc = await fireStore
        .collection(CollectionName.offeredRide)
        .doc(offeredRideId)
        .get();

    if (doc.exists) {
      return OfferedRideModel.fromJson(doc.data() as Map<String, dynamic>);
    }
  } catch (e) {
    log('Error fetching offered ride by ID: $e');
  }

  return null;
}

// Update offered ride status
static Future<bool> updateOfferedRideStatus(String offeredRideId, String status) async {
  try {
    await fireStore
        .collection(CollectionName.offeredRide)
        .doc(offeredRideId)
        .update({'status': status});
    return true;
  } catch (e) {
    log('Error updating offered ride status: $e');
    return false;
  }
}

// Delete an offered ride
static Future<bool> deleteOfferedRide(String offeredRideId) async {
  try {
    await fireStore
        .collection(CollectionName.offeredRide)
        .doc(offeredRideId)
        .delete();
    return true;
  } catch (e) {
    log('Error deleting offered ride: $e');
    return false;
  }
}
static Future<List<OfferedRideModel>> getAllOfferedRides() async {
  try {
    final snapshot = await FirebaseFirestore.instance.collection(CollectionName.offeredRide).get();
    return snapshot.docs.map((doc) => OfferedRideModel.fromJson(doc.data()!..['id'] = doc.id)).toList();
  } catch (e,stacktace) {
    print('Error getting all offered rides: $e');
    print('Stacktrace: $stacktace');
    print('Error getting all offered rides: $e');
    return [];
  }
}

// Adjusted setPublishedRide to take PublishedRideModel
static Future<bool> setPublishedRide(BookingModel publishedRideModel) async {
  try {
    await FirebaseFirestore.instance
        .collection(CollectionName.publishedRides) // You'll need to define this collection name
        .doc(publishedRideModel.id)
        .set(publishedRideModel.toJson());
        print("Published ride set successfully with ID: ${publishedRideModel.id}");
    return true;
  } catch (e,stacktace) {
    print("Error setting published ride: $e");
    print("Stacktrace of published ride : $stacktace");
    return false;
  }
}

// Optional: Method to get published rides
static Future<List<PublishedRideModel>> getPublishedRides() async {
  List<PublishedRideModel> publishedRides = [];
  try {
    QuerySnapshot querySnapshot = await FirebaseFirestore.instance
        .collection(CollectionName.publishedRides)
        .where('isActive', isEqualTo: true)
        .orderBy('publishedAt', descending: true)
        .get();

    for (var doc in querySnapshot.docs) {
      publishedRides.add(PublishedRideModel.fromJson(doc.data() as Map<String, dynamic>));
    }
  } catch (e) {
    print("Error getting published rides: $e");
  }
  return publishedRides;
}

// Optional: Method to update available seats when someone books
static Future<bool> updateAvailableSeats(String publishedRideId, int bookedSeats) async {
  try {
    DocumentSnapshot doc = await FirebaseFirestore.instance
        .collection(CollectionName.publishedRides)
        .doc(publishedRideId)
        .get();

    if (doc.exists) {
      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
      int currentAvailable = int.parse(data['availableSeats'] ?? '0');
      int newAvailable = currentAvailable - bookedSeats;

      await FirebaseFirestore.instance
          .collection(CollectionName.publishedRides)
          .doc(publishedRideId)
          .update({
        'availableSeats': newAvailable.toString(),
        'isActive': newAvailable > 0, // Deactivate if no seats left
      });
      return true;
    }
  } catch (e) {
    print("Error updating available seats: $e");
  }
  return false;
}
//get all ride user request
 static Future<bool> addRideRequest(Map<String, dynamic> rideRequestData) async {
    try {
      // Reference to the ride_requests collection
      CollectionReference rideRequestsRef = fireStore.collection('ride_requests');

      // Add the ride request document with the generated ID
      await rideRequestsRef.doc(rideRequestData['id']).set(rideRequestData);

      print('Ride request added successfully with ID: ${rideRequestData['id']}');
      return true;

    } catch (e) {
      print('Error adding ride request: $e');
      return false;
    }
  }

  // Optional: Function to get ride requests for a specific user
  // Basic version - gets all ride requests
// static Future<List<Map<String, dynamic>>> getUserRideRequests() async {
//   try {
//     QuerySnapshot querySnapshot = await fireStore
//         .collection('ride_requests')
//         .orderBy('createdAt', descending: true)
//         .get();

//     List<Map<String, dynamic>> rideRequests = querySnapshot.docs
//         .map((doc) {
//           Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
//           // Add document ID to the data for easier reference
//           data['docId'] = doc.id;
//           return data;
//         })
//         .toList();

//     print('Fetched ${rideRequests.length} ride requests');
//     return rideRequests;

//   } catch (e) {
//     print('Error fetching user ride requests: $e');
//     return [];
//   }
// }

// Improved version - gets ride requests for specific user
static Future<List<Map<String, dynamic>>> getUserRideRequests({
  String? userId,
  int? limit,
  DateTime? fromDate,
  List<String>? statusFilter,
}) async {
  try {
    Query query = fireStore.collection('ride_requests');

    // Filter by user ID if provided
    if (userId != null && userId.isNotEmpty) {
      query = query.where('userId', isEqualTo: userId);
    }

    // Filter by date if provided
    if (fromDate != null) {
      int fromTimestamp = fromDate.millisecondsSinceEpoch;
      query = query.where('createdAt', isGreaterThanOrEqualTo: fromTimestamp);
    }

    // Filter by status if provided
    if (statusFilter != null && statusFilter.isNotEmpty) {
      query = query.where('status', whereIn: statusFilter);
    }

    // Order by creation date (most recent first)
    query = query.orderBy('createdAt', descending: true);

    // Limit results if specified
    if (limit != null && limit > 0) {
      query = query.limit(limit);
    }

    QuerySnapshot querySnapshot = await query.get();

    List<Map<String, dynamic>> rideRequests = querySnapshot.docs
        .map((doc) {
          Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
          // Add document ID for easier reference
          data['docId'] = doc.id;
          // Add formatted date for UI display
          if (data['createdAt'] != null) {
            data['formattedDate'] = _formatTimestamp(data['createdAt']);
          }
          return data;
        })
        .toList();

    print('Fetched ${rideRequests.length} ride requests for user: ${userId ?? "all users"}');
    return rideRequests;

  } catch (e) {
    print('Error fetching user ride requests: $e');
    print('Stack trace: ${StackTrace.current}');
    return [];
  }
}

// Helper method to format timestamp
static String _formatTimestamp(dynamic timestamp) {
  try {
    DateTime dateTime;
    if (timestamp is int) {
      // Handle milliseconds timestamp
      dateTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
    } else if (timestamp is Timestamp) {
      // Handle Firestore Timestamp
      dateTime = timestamp.toDate();
    } else {
      return 'Invalid date';
    }

    DateTime now = DateTime.now();
    DateTime today = DateTime(now.year, now.month, now.day);
    DateTime docDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (docDate == today) {
      return 'Today ${DateFormat('HH:mm').format(dateTime)}';
    } else if (docDate == today.subtract(Duration(days: 1))) {
      return 'Yesterday ${DateFormat('HH:mm').format(dateTime)}';
    } else {
      return DateFormat('MMM dd, HH:mm').format(dateTime);
    }
  } catch (e) {
    print('Error formatting timestamp: $e');
    return 'Unknown date';
  }
}

// Method to get ride requests with pagination
static Future<Map<String, dynamic>> getUserRideRequestsPaginated({
  String? userId,
  DocumentSnapshot? lastDocument,
  int pageSize = 20,
  DateTime? fromDate,
  List<String>? statusFilter,
}) async {
  try {
    Query query = fireStore.collection('ride_requests');

    // Apply filters
    if (userId != null && userId.isNotEmpty) {
      query = query.where('userId', isEqualTo: userId);
    }

    if (fromDate != null) {
      int fromTimestamp = fromDate.millisecondsSinceEpoch;
      query = query.where('createdAt', isGreaterThanOrEqualTo: fromTimestamp);
    }

    if (statusFilter != null && statusFilter.isNotEmpty) {
      query = query.where('status', whereIn: statusFilter);
    }

    // Order and paginate
    query = query.orderBy('createdAt', descending: true);

    if (lastDocument != null) {
      query = query.startAfterDocument(lastDocument);
    }

    query = query.limit(pageSize);

    QuerySnapshot querySnapshot = await query.get();

    List<Map<String, dynamic>> rideRequests = querySnapshot.docs
        .map((doc) {
          Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
          data['docId'] = doc.id;
          if (data['createdAt'] != null) {
            data['formattedDate'] = _formatTimestamp(data['createdAt']);
          }
          return data;
        })
        .toList();

    return {
      'data': rideRequests,
      'lastDocument': querySnapshot.docs.isNotEmpty ? querySnapshot.docs.last : null,
      'hasMore': querySnapshot.docs.length == pageSize,
      'total': querySnapshot.docs.length,
    };

  } catch (e) {
    print('Error fetching paginated ride requests: $e');
    return {
      'data': <Map<String, dynamic>>[],
      'lastDocument': null,
      'hasMore': false,
      'total': 0,
    };
  }
}

// Method to get ride request statistics
static Future<Map<String, int>> getRideRequestStats({String? userId}) async {
  try {
    Query query = fireStore.collection('ride_requests');

    if (userId != null && userId.isNotEmpty) {
      query = query.where('userId', isEqualTo: userId);
    }

    QuerySnapshot snapshot = await query.get();

    Map<String, int> stats = {
      'total': 0,
      'pending': 0,
      'completed': 0,
      'cancelled': 0,
      'today': 0,
    };

    DateTime now = DateTime.now();
    DateTime startOfToday = DateTime(now.year, now.month, now.day);
    int todayTimestamp = startOfToday.millisecondsSinceEpoch;

    for (var doc in snapshot.docs) {
      Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

      stats['total'] = stats['total']! + 1;

      // Count by status
      String status = data['status']?.toString().toLowerCase() ?? 'unknown';
      if (stats.containsKey(status)) {
        stats[status] = stats[status]! + 1;
      }

      // Count today's requests
      int createdAt = data['createdAt'] ?? 0;
      if (createdAt >= todayTimestamp) {
        stats['today'] = stats['today']! + 1;
      }
    }

    return stats;

  } catch (e) {
    print('Error fetching ride request stats: $e');
    return {
      'total': 0,
      'pending': 0,
      'completed': 0,
      'cancelled': 0,
      'today': 0,
    };
  }
}

  // Optional: Function to update ride request status
  static Future<bool> updateRideRequestStatus(String requestId, String status) async {
    try {
      await fireStore
          .collection('ride_requests')
          .doc(requestId)
          .update({
        'status': status,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      });

      print('Ride request status updated successfully');
      return true;
    } catch (e) {
      print('Error updating ride request status: $e');
      return false;
    }
  }

  // Optional: Function to delete ride request
  // static Future<bool> deleteRideRequest(String requestId) async {
  //   try {
  //     await fireStore
  //         .collection('ride_requests')
  //         .doc(requestId)
  //         .delete();

  //     print('Ride request deleted successfully');
  //     return true;
  //   } catch (e) {
  //     print('Error deleting ride request: $e');
  //     return false;
  //   }
  // }

  // Optional: Function to get all pending ride requests for matching
  static Future<List<Map<String, dynamic>>> getPendingRideRequests() async {
    try {
      QuerySnapshot querySnapshot = await fireStore
          .collection('ride_requests')
          .where('status', isEqualTo: 'pending')
          .orderBy('createdAt', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      print('Error fetching pending ride requests: $e');
      return [];
    }
  }
}