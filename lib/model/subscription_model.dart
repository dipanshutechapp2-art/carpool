
import 'package:cloud_firestore/cloud_firestore.dart';

class SubscriptionModel {
  final String planName;
  final DateTime startDate;
  final DateTime endDate;
  final double price;
  final String status;

  SubscriptionModel({
    required this.planName,
    required this.startDate,
    required this.endDate,
    required this.price,
    required this.status,
  });

factory SubscriptionModel.fromJson(Map<String, dynamic> json) {
  return SubscriptionModel(
    planName: json['planName'] ?? '',
    startDate: (json['startDate'] as Timestamp).toDate(),
    endDate: (json['endDate'] as Timestamp).toDate(),
    price: (json['price'] is int)
        ? (json['price'] as int).toDouble()
        : (json['price'] ?? 0).toDouble(),
    status: json['status'] ?? 'unknown',
  );
}

}
