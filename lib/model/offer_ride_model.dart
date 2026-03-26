import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:poolmate/model/admin_commission.dart';
import 'package:poolmate/model/map/city_list_model.dart';
import 'package:poolmate/model/map/geometry.dart';
import 'package:poolmate/model/stop_over_model.dart';
import 'package:poolmate/model/tax_model.dart';
import 'package:poolmate/model/user_model.dart';
import 'package:poolmate/model/vehicle_information_model.dart';

class OfferedRideModel {
  String? id;
  String? driverId;
  String? userId;
  String? rideId;
  String? userName;
  String? userProfilePic;
  String? pickUpAddress;
  String? dropAddress;

  // Recurring ride fields
  bool? isRecurring;
  List<String>? recurringDays; // ['Monday', 'Tuesday', etc.]
  DateTime? recurringStartDate;
  DateTime? recurringEndDate;
  int? recurringFrequency; // Number of weeks between recurrences

  dynamic? passengerCount;
  dynamic? price;
  dynamic? distance;
  CityModel? pickupLocation;
  CityModel? dropLocation;
  String? status; // "pending", "accepted", "rejected", "completed"
  Timestamp? createdAt;

  // ✅ Added fields from BookingModel
  String? totalSeat;
  String? bookedSeat;
  String? estimatedTime;
  String? pricePerSeat;
  String? luggageAllowed;
  List<dynamic>? bookedUserId;
  List<dynamic>? cancelledUserId;
  List<CityModel>? stopOver;
  List<StopOverModel>? stopOverList;
  VehicleInformationModel? vehicleInformation;
  TravelPreferenceModel? travelPreference;
  Timestamp? departureDateTime;
  bool? womenOnly;
  bool? driverVerify;
  bool? twoPassengerMaxInBack;
  bool? publish;
  Map<String, dynamic>? driverLocation;
  bool? isDriverLocationSharing;
  String? userOfferedPrice; // <--- ADD THIS NEW FIELD

  OfferedRideModel({
    this.id,
    this.driverId,
    this.userId,
    this.rideId,
    this.userName,
    this.userProfilePic,
    this.pickUpAddress,
    this.dropAddress,
    this.passengerCount,
    this.price,
    this.distance,
    this.pickupLocation,
    this.dropLocation,
    this.status = "pending",
    this.createdAt,
    // ✅ Added constructor parameters
    this.totalSeat,
    this.bookedSeat,
    this.estimatedTime,
    this.pricePerSeat,
    this.luggageAllowed,
    this.bookedUserId,
    this.cancelledUserId,
    this.stopOver,
    this.stopOverList,
    this.vehicleInformation,
    this.travelPreference,
    this.departureDateTime,
    this.womenOnly,
    this.driverVerify,
    this.twoPassengerMaxInBack,
    this.publish,
    this.driverLocation,
    this.isDriverLocationSharing,
    this.userOfferedPrice, // <--- ADD THIS TO CONSTRUCTOR
  });

  factory OfferedRideModel.fromJson(Map<String, dynamic> json) {
    return OfferedRideModel(
      id: json['id'],
      driverId: json['driverId'],
      userId: json['userId'],
      rideId: json['rideId'],
      userName: json['userName'],
      userProfilePic: json['userProfilePic'],
      pickUpAddress: json['pickUpAddress'],
      dropAddress: json['dropAddress'],
      passengerCount: json['passengerCount'],
      price: json['price'],
      distance: json['distance'],
      pickupLocation: json['pickupLocation'] != null
          ? CityModel.fromJson(json['pickupLocation'])
          : null,
      dropLocation: json['dropLocation'] != null
          ? CityModel.fromJson(json['dropLocation'])
          : null,
      status: json['status'],
      createdAt: json['createdAt'],
      // ✅ Added new fields parsing
      totalSeat: json['totalSeat'],
      bookedSeat: json['bookedSeat'] ?? "0",
      estimatedTime: json['estimatedTime'],
      pricePerSeat: json['pricePerSeat'],
      luggageAllowed: json['luggageAllowed'],
      bookedUserId: json['bookedUserId'] ?? [],
      cancelledUserId: json['cancelledUserId'] ?? [],
      stopOver: json['stopOver'] != null
          ? (json['stopOver'] as List).map((v) => CityModel.fromJson(v)).toList()
          : null,
      stopOverList: json['stopOverList'] != null
          ? (json['stopOverList'] as List).map((v) => StopOverModel.fromJson(v)).toList()
          : null,
      vehicleInformation: json['vehicleInformation'] != null
          ? VehicleInformationModel.fromJson(json['vehicleInformation'])
          : null,
      travelPreference: json['travelPreference'] != null
          ? TravelPreferenceModel.fromJson(json['travelPreference'])
          : null,
      departureDateTime: json['departureDateTime'],
      womenOnly: json['womenOnly'],
      driverVerify: json['driverVerify'],
      twoPassengerMaxInBack: json['twoPassengerMaxInBack'],
      publish: json['publish'],
      driverLocation: json['driverLocation'],
      isDriverLocationSharing: json['isDriverLocationSharing'] ?? false,
      userOfferedPrice: json['userOfferedPrice'], // <--- ADD THIS TO FROMJSON
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'driverId': driverId,
      'userId': userId,
      'rideId': rideId,
      'userName': userName,
      'userProfilePic': userProfilePic,
      'pickUpAddress': pickUpAddress,
      'dropAddress': dropAddress,
      'passengerCount': passengerCount,
      'price': price,
      'distance': distance,
      'pickupLocation': pickupLocation?.toJson(),
      'dropLocation': dropLocation?.toJson(),
      'status': status,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
      // ✅ Added new fields to JSON
      'totalSeat': totalSeat,
      'bookedSeat': bookedSeat,
      'estimatedTime': estimatedTime,
      'pricePerSeat': pricePerSeat,
      'luggageAllowed': luggageAllowed,
      'bookedUserId': bookedUserId,
      'cancelledUserId': cancelledUserId,
      'stopOver': stopOver?.map((v) => v.toJson()).toList(),
      'stopOverList': stopOverList?.map((v) => v.toJson()).toList(),
      'vehicleInformation': vehicleInformation?.toJson(),
      'travelPreference': travelPreference?.toJson(),
      'departureDateTime': departureDateTime,
      'womenOnly': womenOnly,
      'driverVerify': driverVerify,
      'twoPassengerMaxInBack': twoPassengerMaxInBack,
      'publish': publish,
      'driverLocation': driverLocation,
      'isDriverLocationSharing': isDriverLocationSharing,
      'userOfferedPrice': userOfferedPrice, // <--- ADD THIS TO TOJSON
    };
  }
}