import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:poolmate/model/subscription_model.dart';
import 'package:poolmate/utils/fire_store_utils.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  late Future<List<SubscriptionModel>> _futureSubscriptions;

  @override
  void initState() {
    super.initState();
    _futureSubscriptions = FireStoreUtils.getUserSubscriptions();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Subscriptions'),
        backgroundColor: Colors.blueAccent,
      ),
      body: FutureBuilder<List<SubscriptionModel>>(
        future: _futureSubscriptions,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No subscriptions found.'));
          }

          final subs = snapshot.data!;
          return ListView.builder(
            itemCount: subs.length,
            itemBuilder: (context, index) {
              final sub = subs[index];
              return Card(
                margin: const EdgeInsets.all(12),
                child: ListTile(
                  title: Text(sub.planName, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    'Start: ${DateFormat.yMMMd().format(sub.startDate)}\n'
                    'End: ${DateFormat.yMMMd().format(sub.endDate)}\n'
                    'Status: ${sub.status}',
                  ),
                  trailing: Text('\$${sub.price.toStringAsFixed(2)}'),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
