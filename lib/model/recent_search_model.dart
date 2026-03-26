// // import 'package:cloud_firestore/cloud_firestore.dart';
// // import 'package:poolmate/model/map/geometry.dart';

// // class RecentSearchModel {
// //   String? id;
// //   String? userId;
// //   String? pickUpAddress;
// //   String? dropAddress;
// //   Location? pickUpLocation;
// //   Location? dropLocation;
// //   String? person;
// //   Timestamp? bookedDate;
// //   Timestamp? createdAt;

// //   RecentSearchModel({this.id, this.userId,this.pickUpAddress,this.dropAddress, this.pickUpLocation, this.dropLocation, this.person, this.bookedDate, this.createdAt});

// //   RecentSearchModel.fromJson(Map<String, dynamic> json) {
// //     id = json['id'] ?? '';
// //     userId = json['userId'] ?? '';
// //     pickUpAddress = json['pickUpAddress'] ?? '';
// //     dropAddress = json['dropAddress'] ?? '';
// //     pickUpLocation = json['pickUpLocation'] != null ? Location.fromJson(json['pickUpLocation']) : null;
// //     dropLocation = json['dropLocation'] != null ? Location.fromJson(json['dropLocation']) : null;
// //     person = json['person'];
// //     bookedDate = json['bookedDate'];
// //     createdAt = json['createdAt'];
// //   }

// //   Map<String, dynamic> toJson() {
// //     final Map<String, dynamic> data = <String, dynamic>{};
// //     if (pickUpLocation != null) {
// //       data['pickUpLocation'] = pickUpLocation!.toJson();
// //     }
// //     if (dropLocation != null) {
// //       data['dropLocation'] = dropLocation!.toJson();
// //     }
// //     data['pickUpAddress'] = pickUpAddress;
// //     data['dropAddress'] = dropAddress;
// //     data['person'] = person;
// //     data['bookedDate'] = bookedDate;
// //     data['createdAt'] = createdAt;
// //     data['id'] = id;
// //     data['userId'] = userId;
// //     return data;
// //   }
// // }

// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:poolmate/model/map/geometry.dart';

// class RecentSearchModel {
//   String? id;
//   String? userId;
//   String? pickUpAddress;
//   String? dropAddress;
//   Location? pickUpLocation;
//   Location? dropLocation;
//   String? person;
//   Timestamp? bookedDate;
//   Timestamp? createdAt;

//   RecentSearchModel({
//     this.id,
//     this.userId,
//     this.pickUpAddress,
//     this.dropAddress,
//     this.pickUpLocation,
//     this.dropLocation,
//     this.person,
//     this.bookedDate,
//     this.createdAt
//   });

//   RecentSearchModel.fromJson(Map<String, dynamic> json) {
//     id = json['id'] ?? '';
//     userId = json['userId'] ?? '';
    
//     // Handle address fields - map from your Firestore structure
//     pickUpAddress = json['pickUpAddress'] ?? 
//                    json['pickupLocation']?['address'] ?? 
//                    '';
//     dropAddress = json['dropAddress'] ?? 
//                  json['dropLocation']?['address'] ?? 
//                  '';
    
//     // Handle location objects - map from your Firestore structure
//     pickUpLocation = json['pickUpLocation'] != null 
//         ? Location.fromJson(json['pickUpLocation']) 
//         : (json['pickupLocation'] != null 
//             ? Location.fromJson(json['pickupLocation']) 
//             : null);
            
//     dropLocation = json['dropLocation'] != null 
//         ? Location.fromJson(json['dropLocation']) 
//         : (json['dropLocation'] != null 
//             ? Location.fromJson(json['dropLocation']) 
//             : null);
    
//     person = json['person'];
    
//     // FIX: Convert int to Timestamp for bookedDate
//     bookedDate = _convertToTimestamp(json['bookedDate']);
    
//     // FIX: Convert int to Timestamp for createdAt
//     createdAt = _convertToTimestamp(json['createdAt']);
//   }

//   // Helper method to convert various timestamp formats to Timestamp
//   static Timestamp? _convertToTimestamp(dynamic value) {
//     if (value == null) return null;
    
//     try {
//       if (value is Timestamp) {
//         // Already a Timestamp
//         return value;
//       } else if (value is int) {
//         // Convert milliseconds to Timestamp
//         return Timestamp.fromMillisecondsSinceEpoch(value);
//       } else if (value is String) {
//         // Try to parse string as int first
//         int? millis = int.tryParse(value);
//         if (millis != null) {
//           return Timestamp.fromMillisecondsSinceEpoch(millis);
//         }
//       }
//       return null;
//     } catch (e) {
//       print('Error converting timestamp: $e');
//       return null;
//     }
//   }

//   Map<String, dynamic> toJson() {
//     final Map<String, dynamic> data = <String, dynamic>{};
    
//     if (pickUpLocation != null) {
//       data['pickUpLocation'] = pickUpLocation!.toJson();
//     }
//     if (dropLocation != null) {
//       data['dropLocation'] = dropLocation!.toJson();
//     }
    
//     data['pickUpAddress'] = pickUpAddress;
//     data['dropAddress'] = dropAddress;
//     data['person'] = person;
//     data['bookedDate'] = bookedDate;
//     data['createdAt'] = createdAt;
//     data['id'] = id;
//     data['userId'] = userId;
    
//     return data;
//   }

//   // Helper methods for easier date handling
//   DateTime? get createdAtDateTime {
//     return createdAt?.toDate();
//   }

//   DateTime? get bookedDateTime {
//     return bookedDate?.toDate();
//   }

//   String get formattedCreatedAt {
//     if (createdAt == null) return 'Unknown';
    
//     DateTime dateTime = createdAt!.toDate();
//     DateTime now = DateTime.now();
//     DateTime today = DateTime(now.year, now.month, now.day);
//     DateTime docDate = DateTime(dateTime.year, dateTime.month, dateTime.day);
    
//     if (docDate == today) {
//       return 'Today ${_formatTime(dateTime)}';
//     } else if (docDate == today.subtract(Duration(days: 1))) {
//       return 'Yesterday ${_formatTime(dateTime)}';
//     } else {
//       return '${_formatDate(dateTime)} ${_formatTime(dateTime)}';
//     }
//   }

//   String _formatTime(DateTime dateTime) {
//     return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
//   }

//   String _formatDate(DateTime dateTime) {
//     const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
//                    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
//     return '${months[dateTime.month - 1]} ${dateTime.day}';
//   }
// }

// import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:poolmate/model/map/geometry.dart';

// class RecentSearchModel {
//   String? id;
//   String? userId;
//   String? pickUpAddress;
//   String? dropAddress;
//   Location? pickUpLocation;
//   Location? dropLocation;
//   String? person;
//   Timestamp? bookedDate;
//   Timestamp? createdAt;
//   bool? hasOffered; // New optional parameter

//   RecentSearchModel({
//     this.id,
//     this.userId,
//     this.pickUpAddress,
//     this.dropAddress,
//     this.pickUpLocation,
//     this.dropLocation,
//     this.person,
//     this.bookedDate,
//     this.createdAt,
//     this.hasOffered, // Added to constructor
//   });

//   RecentSearchModel.fromJson(Map<String, dynamic> json) {
//     id = json['id'] ?? '';
//     userId = json['userId'] ?? '';
    
//     // Handle address fields - map from your Firestore structure
//     pickUpAddress = json['pickUpAddress'] ?? 
//                    json['pickupLocation']?['address'] ?? 
//                    '';
//     dropAddress = json['dropAddress'] ?? 
//                  json['dropLocation']?['address'] ?? 
//                  '';
    
//     // Handle location objects - map from your Firestore structure
//     pickUpLocation = json['pickUpLocation'] != null 
//         ? Location.fromJson(json['pickUpLocation']) 
//         : (json['pickupLocation'] != null 
//             ? Location.fromJson(json['pickupLocation']) 
//             : null);
            
//     dropLocation = json['dropLocation'] != null 
//         ? Location.fromJson(json['dropLocation']) 
//         : (json['dropLocation'] != null 
//             ? Location.fromJson(json['dropLocation']) 
//             : null);
    
//     person = json['person'];
    
//     // FIX: Convert int to Timestamp for bookedDate
//     bookedDate = _convertToTimestamp(json['bookedDate']);
    
//     // FIX: Convert int to Timestamp for createdAt
//     createdAt = _convertToTimestamp(json['createdAt']);
    
//     // Handle hasOffered - it may or may not be present
//     hasOffered = json['hasOffered'] as bool?;
//   }

//   // Helper method to convert various timestamp formats to Timestamp
//   static Timestamp? _convertToTimestamp(dynamic value) {
//     if (value == null) return null;
    
//     try {
//       if (value is Timestamp) {
//         // Already a Timestamp
//         return value;
//       } else if (value is int) {
//         // Convert milliseconds to Timestamp
//         return Timestamp.fromMillisecondsSinceEpoch(value);
//       } else if (value is String) {
//         // Try to parse string as int first
//         int? millis = int.tryParse(value);
//         if (millis != null) {
//           return Timestamp.fromMillisecondsSinceEpoch(millis);
//         }
//       }
//       return null;
//     } catch (e) {
//       print('Error converting timestamp: $e');
//       return null;
//     }
//   }

//   Map<String, dynamic> toJson() {
//     final Map<String, dynamic> data = <String, dynamic>{};
    
//     if (pickUpLocation != null) {
//       data['pickUpLocation'] = pickUpLocation!.toJson();
//     }
//     if (dropLocation != null) {
//       data['dropLocation'] = dropLocation!.toJson();
//     }
    
//     data['pickUpAddress'] = pickUpAddress;
//     data['dropAddress'] = dropAddress;
//     data['person'] = person;
//     data['bookedDate'] = bookedDate;
//     data['createdAt'] = createdAt;
//     data['id'] = id;
//     data['userId'] = userId;
    
//     // Only include hasOffered if it's not null
//     if (hasOffered != null) {
//       data['hasOffered'] = hasOffered;
//     }
    
//     return data;
//   }

//   // Helper methods for easier date handling
//   DateTime? get createdAtDateTime {
//     return createdAt?.toDate();
//   }

//   DateTime? get bookedDateTime {
//     return bookedDate?.toDate();
//   }

//   String get formattedCreatedAt {
//     if (createdAt == null) return 'Unknown';
    
//     DateTime dateTime = createdAt!.toDate();
//     DateTime now = DateTime.now();
//     DateTime today = DateTime(now.year, now.month, now.day);
//     DateTime docDate = DateTime(dateTime.year, dateTime.month, dateTime.day);
    
//     if (docDate == today) {
//       return 'Today ${_formatTime(dateTime)}';
//     } else if (docDate == today.subtract(Duration(days: 1))) {
//       return 'Yesterday ${_formatTime(dateTime)}';
//     } else {
//       return '${_formatDate(dateTime)} ${_formatTime(dateTime)}';
//     }
//   }

//   String _formatTime(DateTime dateTime) {
//     return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
//   }

//   String _formatDate(DateTime dateTime) {
//     const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
//                    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
//     return '${months[dateTime.month - 1]} ${dateTime.day}';
//   }

//   // Helper method to check if an offer was made
//   bool get isOffered => hasOffered == true;
// }

// above is also riight but without usinf the requested date time 

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:poolmate/model/map/geometry.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart'; // Assuming Location model is here or in another import

// Assuming a Location class exists like this for context:
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:poolmate/model/map/geometry.dart';
import 'package:poolmate/utils/fire_store_utils.dart'; // Assuming this import exists for Location
class RecentSearchModel {
  String? id;
  String? userId;
  String? pickUpAddress;
  String? dropAddress;
  Location? pickUpLocation;
  Location? dropLocation;
  String? person;
  Timestamp? bookedDate;
  Timestamp? createdAt;
  bool? hasOffered;
  dynamic? requestedDateTime;
  dynamic userOfferedPrice;
  dynamic requestedDate;
  String? createdBy; // NEW: Added field to store current user ID

  // --- NEW: Added fields for recurring ride requests ---
  bool? isRecurring;
  Map<String, String>? recurringDays; // Stores {'dayName': 'TimeOfDay(HH:mm)'}

  RecentSearchModel({
    this.id,
    this.userId,
    this.pickUpAddress,
    this.dropAddress,
    this.pickUpLocation,
    this.dropLocation,
    this.person,
    this.bookedDate,
    this.createdAt,
    this.hasOffered,
    this.requestedDateTime,
    this.userOfferedPrice,
    this.requestedDate,
    String? createdBy, // NEW: Initialize createdBy field
    // --- NEW: Initialize new fields ---
    this.isRecurring,
    this.recurringDays,
  }) : createdBy = createdBy ?? FireStoreUtils.getCurrentUid();

  RecentSearchModel.fromJson(Map<String, dynamic> json) {
    id = json['id'] ?? '';
    userId = json['userId'] ?? '';

    pickUpAddress = json['pickUpAddress'] ?? json['pickupLocation']?['address'] ?? '';
    dropAddress = json['dropAddress'] ?? json['dropLocation']?['address'] ?? '';

    pickUpLocation = json['pickUpLocation'] != null
        ? Location.fromJson(json['pickUpLocation'])
        : (json['pickupLocation'] != null
            ? Location.fromJson(json['pickupLocation'])
            : null);

    dropLocation = json['dropLocation'] != null
        ? Location.fromJson(json['dropLocation'])
        : (json['dropLocation'] != null // This 'dropLocation' in condition should probably be 'json['dropLocation']?['location']' if it's nested
            ? Location.fromJson(json['dropLocation'])
            : null);

    person = json['person'];

    // `bookedDate` should be null for recurring rides
    bookedDate = _convertToTimestamp(json['bookedDate']);
    createdAt = _convertToTimestamp(json['createdAt']);

    hasOffered = json['hasOffered'] as bool?;

    requestedDateTime = json['requestedDateTime'] as dynamic;

    userOfferedPrice = json['userOfferedPrice'];
    requestedDate = json['requestedDate']; // This will be 'Recurring' for recurring rides

    createdBy = json['createdBy'] as String? ?? FireStoreUtils.getCurrentUid(); // NEW: Deserialize createdBy field with fallback

    // --- NEW: Deserialize new fields ---
    isRecurring = json['isRecurring'] as bool?;
    // Ensure recurringDays is handled as Map<String, String>
    recurringDays = (json['recurringDays'] as Map<String, dynamic>?)
        ?.map((key, value) => MapEntry(key, value.toString()));
  }

  static Timestamp? _convertToTimestamp(dynamic value) {
    if (value == null) return null;

    try {
      if (value is Timestamp) {
        return value;
      } else if (value is int) {
        return Timestamp.fromMillisecondsSinceEpoch(value);
      } else if (value is String) {
        int? millis = int.tryParse(value);
        if (millis != null) {
          return Timestamp.fromMillisecondsSinceEpoch(millis);
        }
      }
      return null;
    } catch (e) {
      print('Error converting timestamp: $e');
      return null;
    }
  }

  // --- NEW: Helper method to safely convert to double ---
  // (This method is not used in fromJson but kept as it was in your provided code,
  // it might be used elsewhere, keep it for consistency)
  static double? _convertToDouble(dynamic value) {
    if (value == null) return null;

    try {
      if (value is double) {
        return value;
      } else if (value is int) {
        return value.toDouble();
      } else if (value is String) {
        return double.tryParse(value);
      }
      return null;
    } catch (e) {
      print('Error converting to double: $e');
      return null;
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};

    if (pickUpLocation != null) {
      data['pickUpLocation'] = pickUpLocation!.toJson();
    }
    if (dropLocation != null) {
      data['dropLocation'] = dropLocation!.toJson();
    }

    data['pickUpAddress'] = pickUpAddress;
    data['dropAddress'] = dropAddress;
    data['person'] = person;
    // Only include bookedDate if it's not a recurring ride, or if it's explicitly set
    if (bookedDate != null && !(isRecurring ?? false)) {
      data['bookedDate'] = bookedDate;
    } else if (isRecurring ?? false) {
      // For recurring rides, explicitly set bookedDate to null in JSON if it's not needed
      data['bookedDate'] = null;
    }
    data['createdAt'] = createdAt;
    data['id'] = id;
    data['userId'] = userId;

    if (hasOffered != null) {
      data['hasOffered'] = hasOffered;
    }

    // Only include requestedDateTime if it's not a recurring ride
    if (requestedDateTime != null && !(isRecurring ?? false)) {
      data['requestedDateTime'] = requestedDateTime;
    } else if (isRecurring ?? false) {
      // For recurring, requestedDateTime is not applicable
      data['requestedDateTime'] = null;
    }

    if (userOfferedPrice != null) {
      data['userOfferedPrice'] = userOfferedPrice;
    }

    // Include requestedDate (will be 'Recurring' or a specific date string)
    if (requestedDate != null) {
      data['requestedDate'] = requestedDate;
    }

    // NEW: Include createdBy field in JSON (always include with current user ID if null)
    data['createdBy'] = createdBy ?? FireStoreUtils.getCurrentUid();

    // --- NEW: Include new fields in JSON ---
    if (isRecurring != null) {
      data['isRecurring'] = isRecurring;
    }
    if (recurringDays != null) {
      data['recurringDays'] = recurringDays;
    }

    return data;
  }

  DateTime? get createdAtDateTime {
    return createdAt?.toDate();
  }

  DateTime? get bookedDateTime {
    // Return null if it's a recurring ride as per design
    return (isRecurring ?? false) ? null : bookedDate?.toDate();
  }

  String get formattedRequestedDateTime {
    // For recurring, requestedDateTime should be empty, actual time is in recurringDays
    return (isRecurring ?? false) ? '' : (requestedDateTime ?? 'Not specified');
  }

  String get formattedUserOfferedPrice {
    if (userOfferedPrice == null) return 'No price offered';
    // Assuming Constant.currencyModel!.symbol exists and is handled correctly
    return '\$${userOfferedPrice!}';
  }

  String get formattedRequestedDate {
    if (requestedDate == null) return 'Date not specified';
    return requestedDate.toString();
  }

  String get formattedCreatedAt {
    if (createdAt == null) return 'Unknown';

    DateTime dateTime = createdAt!.toDate();
    DateTime now = DateTime.now();
    DateTime today = DateTime(now.year, now.month, now.day);
    DateTime docDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (docDate == today) {
      return 'Today ${_formatTime(dateTime)}';
    } else if (docDate == today.subtract(const Duration(days: 1))) {
      return 'Yesterday ${_formatTime(dateTime)}';
    } else {
      return '${_formatDate(dateTime)} ${_formatTime(dateTime)}';
    }
  }

  String _formatTime(DateTime dateTime) {
    return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  String _formatDate(DateTime dateTime) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[dateTime.month - 1]} ${dateTime.day}';
  }

  bool get isOffered => hasOffered == true;

  // --- NEW: Getter for checking if it's a recurring ride ---
  bool get isRecurringRide => isRecurring == true;
}