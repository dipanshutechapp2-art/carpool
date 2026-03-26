import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:poolmate/model/admin_commission.dart';
import 'package:poolmate/model/map/city_list_model.dart';
import 'package:poolmate/model/map/geometry.dart';
import 'package:poolmate/model/stop_over_model.dart';
import 'package:poolmate/model/tax_model.dart';
import 'package:poolmate/model/user_model.dart';
import 'package:poolmate/model/vehicle_information_model.dart';

// booking_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:poolmate/model/admin_commission.dart';
import 'package:poolmate/model/map/city_list_model.dart';
import 'package:poolmate/model/map/geometry.dart';
import 'package:poolmate/model/stop_over_model.dart';
import 'package:poolmate/model/tax_model.dart';
import 'package:poolmate/model/user_model.dart';
import 'package:poolmate/model/vehicle_information_model.dart';

class BookingModel {
  String? id;
  String? status;
  String? createdBy;
  String? totalSeat;
  String? bookedSeat;
  String? distance;
  String? estimatedTime;
  String? pricePerSeat;
  String? luggageAllowed;
  String? pickUpAddress;
  String? dropAddress;
  CityModel? pickupLocation;
  CityModel? dropLocation;
  List<dynamic>? bookedUserId;
  List<dynamic>? cancelledUserId;
  List<CityModel>? stopOver;
  List<StopOverModel>? stopOverList;
  VehicleInformationModel? vehicleInformation;
  TravelPreferenceModel? travelPreference;
  Timestamp? departureDateTime;
  Timestamp? createdAt;
  bool? womenOnly;
  bool? driverVerify;
  bool? twoPassengerMaxInBack;
  bool? publish;

  // New fields for recurring ride
  bool? isRecurringRide; // Indicates if this ride is part of a recurring pattern
  Map<String, String>? recurringDaysTime; // Stores the recurring pattern: DayName -> TimeOfDay string
  // Optional: Add more fields for recurring ride start/end dates if needed for your server logic
  // Timestamp? recurringStartDate;
  // Timestamp? recurringEndDate;

  Map<String, dynamic>? driverLocation;
  bool? isDriverLocationSharing;

  BookingModel({
    this.id,
    this.status,
    this.createdBy,
    this.totalSeat,
    this.bookedSeat,
    this.distance,
    this.estimatedTime,
    this.pricePerSeat,
    this.luggageAllowed,
    this.pickUpAddress,
    this.dropAddress,
    this.pickupLocation,
    this.dropLocation,
    this.stopOver,
    this.stopOverList,
    this.vehicleInformation,
    this.departureDateTime,
    this.createdAt,
    this.bookedUserId,
    this.cancelledUserId,
    this.womenOnly,
    this.driverVerify,
    this.twoPassengerMaxInBack,
    this.travelPreference,
    this.publish,
    this.driverLocation,
    this.isDriverLocationSharing,
    // Initialize new fields
    this.isRecurringRide,
    this.recurringDaysTime,
    // this.recurringStartDate,
    // this.recurringEndDate,
  });

  BookingModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    status = json['status'];
    createdBy = json['createdBy'];
    totalSeat = json['totalSeat'];
    bookedSeat = json['bookedSeat'] ?? "0";
    pricePerSeat = json['pricePerSeat'];
    luggageAllowed = json['luggageAllowed'];
    distance = json['distance'];
    estimatedTime = json['estimatedTime'];
    pickUpAddress = json['pickUpAddress'];
    dropAddress = json['dropAddress'];
    pickupLocation = json['pickupLocation'] != null ? CityModel.fromJson(json['pickupLocation']) : null;
    dropLocation = json['dropLocation'] != null ? CityModel.fromJson(json['dropLocation']) : null;

    vehicleInformation = json['vehicleInformation'] != null
        ? VehicleInformationModel.fromJson(json['vehicleInformation'])
        : null;

    if (json['stopOver'] != null) {
      stopOver = <CityModel>[];
      json['stopOver'].forEach((v) {
        stopOver!.add(CityModel.fromJson(v));
      });
    }

    if (json['stopOverList'] != null) {
      stopOverList = <StopOverModel>[];
      json['stopOverList'].forEach((v) {
        stopOverList!.add(StopOverModel.fromJson(v));
      });
    }

    departureDateTime = json['departureDateTime'];
    createdAt = json['createdAt'];
    bookedUserId = json['bookedUserId'] ?? [];
    cancelledUserId = json['cancelledUserId'] ?? [];
    womenOnly = json['womenOnly'];
    driverVerify = json['driverVerify'];
    twoPassengerMaxInBack = json['twoPassengerMaxInBack'];
    publish = json['publish'];

    travelPreference = json['travelPreference'] != null
        ? TravelPreferenceModel.fromJson(json['travelPreference'])
        : null;

    driverLocation = json['driverLocation'];
    isDriverLocationSharing = json['isDriverLocationSharing'] ?? false;

    // Deserialize new fields
    isRecurringRide = json['isRecurringRide'];
    if (json['recurringDaysTime'] != null) {
      recurringDaysTime = Map<String, String>.from(json['recurringDaysTime']);
    }
    // recurringStartDate = json['recurringStartDate'];
    // recurringEndDate = json['recurringEndDate'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['status'] = status;
    data['createdBy'] = createdBy;
    data['totalSeat'] = totalSeat;
    data['bookedSeat'] = bookedSeat;
    data['pricePerSeat'] = pricePerSeat;
    data['luggageAllowed'] = luggageAllowed;
    data['distance'] = distance;
    data['estimatedTime'] = estimatedTime;
    data['pickUpAddress'] = pickUpAddress;
    data['dropAddress'] = dropAddress;

    if (pickupLocation != null) {
      data['pickupLocation'] = pickupLocation!.toJson();
    }

    if (dropLocation != null) {
      data['dropLocation'] = dropLocation!.toJson();
    }

    if (stopOver != null) {
      data['stopOver'] = stopOver!.map((v) => v.toJson()).toList();
    }

    if (stopOverList != null) {
      data['stopOverList'] = stopOverList!.map((v) => v.toJson()).toList();
    }

    if (vehicleInformation != null) {
      data['vehicleInformation'] = vehicleInformation!.toJson();
    }

    data['departureDateTime'] = departureDateTime;
    data['createdAt'] = createdAt;
    data['bookedUserId'] = bookedUserId;
    data['cancelledUserId'] = cancelledUserId;
    data['womenOnly'] = womenOnly;
    data['driverVerify'] = driverVerify;
    data['twoPassengerMaxInBack'] = twoPassengerMaxInBack;
    data['publish'] = publish;

    if (travelPreference != null) {
      data['travelPreference'] = travelPreference!.toJson();
    }

    data['driverLocation'] = driverLocation;
    data['isDriverLocationSharing'] = isDriverLocationSharing;

    // Serialize new fields
    data['isRecurringRide'] = isRecurringRide;
    data['recurringDaysTime'] = recurringDaysTime;
    // data['recurringStartDate'] = recurringStartDate;
    // data['recurringEndDate'] = recurringEndDate;

    return data;
  }
}


class BookedUserModel {
  Timestamp? createdAt;
  String? id;
  String? bookedSeat;
  String? subTotal;
  bool? paymentStatus;
  String? paymentType;
  StopOverModel? stopOver;
  Location? pickupLocation;
  Location? dropLocation;
  List<TaxModel>? taxList;
  AdminCommission? adminCommission;

  BookedUserModel({
    this.createdAt,
    this.id,
    this.bookedSeat,
    this.paymentStatus,
    this.stopOver,
    this.paymentType,
    this.pickupLocation,
    this.dropLocation,
    this.taxList,
    this.adminCommission,
  });

  BookedUserModel.fromJson(Map<String, dynamic> json) {
    createdAt = json['createdAt'];
    id = json['id'];
    bookedSeat = json['bookedSeat'];
    subTotal = json['subTotal'];
    paymentStatus = json['paymentStatus'];
    paymentType = json['paymentType'];
    stopOver = json['stopOver'] != null ? StopOverModel.fromJson(json['stopOver']) : null;
    pickupLocation = json['pickupLocation'] != null ? Location.fromJson(json['pickupLocation']) : null;
    dropLocation = json['dropLocation'] != null ? Location.fromJson(json['dropLocation']) : null;
    if (json['taxList'] != null) {
      taxList = <TaxModel>[];
      json['taxList'].forEach((v) {
        taxList!.add(TaxModel.fromJson(v));
      });
    }
    adminCommission = json['adminCommission'] != null ? AdminCommission.fromJson(json['adminCommission']) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['createdAt'] = createdAt;
    data['id'] = id;
    data['bookedSeat'] = bookedSeat;
    data['subTotal'] = subTotal;
    data['paymentStatus'] = paymentStatus;
    data['paymentType'] = paymentType;
    if (stopOver != null) {
      data['stopOver'] = stopOver!.toJson();
    }
    if (pickupLocation != null) {
      data['pickupLocation'] = pickupLocation!.toJson();
    }
    if (dropLocation != null) {
      data['dropLocation'] = dropLocation!.toJson();
    }
    if (taxList != null) {
      data['taxList'] = taxList!.map((v) => v.toJson()).toList();
    }
    if (adminCommission != null) {
      data['adminCommission'] = adminCommission!.toJson();
    }
    return data;
  }
}
