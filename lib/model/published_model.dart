
import 'package:cloud_firestore/cloud_firestore.dart';

class PublishedRideModel {
  String? id;
  String? bookingId;
  String? driverId;
  String? totalSeat;
  String? availableSeats;
  String? pricePerSeat;
  String? pickUpAddress;
  String? dropAddress;
  dynamic pickupLocation;
  dynamic dropLocation;
  List<dynamic>? stopOver;
  dynamic vehicleInformation;
  Timestamp? departureDateTime;
  String? distance;
  String? estimatedTime;
  Timestamp? publishedAt;
  bool? twoPassengerMaxInBack;
  bool? womenOnly;
  String? luggageAllowed;
  List<dynamic>? stopOverList;
  bool? isActive;
  dynamic travelPreference;
  bool? driverVerify;
  dynamic driverInfo;
  List<String>? bookedByUsers; // To track who booked this ride

  PublishedRideModel({
    this.id,
    this.bookingId,
    this.driverId,
    this.totalSeat,
    this.availableSeats,
    this.pricePerSeat,
    this.pickUpAddress,
    this.dropAddress,
    this.pickupLocation,
    this.dropLocation,
    this.stopOver,
    this.vehicleInformation,
    this.departureDateTime,
    this.distance,
    this.estimatedTime,
    this.publishedAt,
    this.twoPassengerMaxInBack,
    this.womenOnly,
    this.luggageAllowed,
    this.stopOverList,
    this.isActive,
    this.travelPreference,
    this.driverVerify,
    this.driverInfo,
    this.bookedByUsers,
  });

  PublishedRideModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    bookingId = json['bookingId'];
    driverId = json['driverId'];
    totalSeat = json['totalSeat'];
    availableSeats = json['availableSeats'];
    pricePerSeat = json['pricePerSeat'];
    pickUpAddress = json['pickUpAddress'];
    dropAddress = json['dropAddress'];
    pickupLocation = json['pickupLocation'];
    dropLocation = json['dropLocation'];
    stopOver = json['stopOver'];
    vehicleInformation = json['vehicleInformation'];
    departureDateTime = json['departureDateTime'];
    distance = json['distance'];
    estimatedTime = json['estimatedTime'];
    publishedAt = json['publishedAt'];
    twoPassengerMaxInBack = json['twoPassengerMaxInBack'];
    womenOnly = json['womenOnly'];
    luggageAllowed = json['luggageAllowed'];
    stopOverList = json['stopOverList'];
    isActive = json['isActive'];
    travelPreference = json['travelPreference'];
    driverVerify = json['driverVerify'];
    driverInfo = json['driverInfo'];
    bookedByUsers = json['bookedByUsers'] != null 
        ? List<String>.from(json['bookedByUsers']) 
        : [];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['bookingId'] = bookingId;
    data['driverId'] = driverId;
    data['totalSeat'] = totalSeat;
    data['availableSeats'] = availableSeats;
    data['pricePerSeat'] = pricePerSeat;
    data['pickUpAddress'] = pickUpAddress;
    data['dropAddress'] = dropAddress;
    data['pickupLocation'] = pickupLocation;
    data['dropLocation'] = dropLocation;
    data['stopOver'] = stopOver;
    data['vehicleInformation'] = vehicleInformation;
    data['departureDateTime'] = departureDateTime;
    data['distance'] = distance;
    data['estimatedTime'] = estimatedTime;
    data['publishedAt'] = publishedAt;
    data['twoPassengerMaxInBack'] = twoPassengerMaxInBack;
    data['womenOnly'] = womenOnly;
    data['luggageAllowed'] = luggageAllowed;
    data['stopOverList'] = stopOverList;
    data['isActive'] = isActive;
    data['travelPreference'] = travelPreference;
    data['driverVerify'] = driverVerify;
    data['driverInfo'] = driverInfo;
    data['bookedByUsers'] = bookedByUsers;
    return data;
  }
}