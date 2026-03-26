import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:poolmate/model/booking_model.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:provider/provider.dart';
import 'package:poolmate/utils/dark_theme_provider.dart';

// Import the helper function for TimeOfDay formatting
import 'recuring_tab.dart'; // Assuming _formatTimeOfDayString is in recuring_tab.dart

class RecurringOfferDetailsBottomSheet extends StatelessWidget {
  final BookingModel offer;

  const RecurringOfferDetailsBottomSheet({
    Key? key,
    required this.offer,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: themeChange.getThem() ? AppThemeData.grey600 : AppThemeData.grey300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Recurring Ride Offer',
                        style: TextStyle(
                          fontSize: 20,
                          fontFamily: AppThemeData.bold,
                          color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'ID: ${offer.id?.substring(0, 8)}...',
                        style: TextStyle(
                          fontSize: 13,
                          color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: themeChange.getThem() ? AppThemeData.grey800 : AppThemeData.grey100,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(
                      Icons.close,
                      color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600,
                    ),
                    padding: const EdgeInsets.all(8),
                  ),
                ),
              ],
            ),
          ),
          Divider(color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200, height: 1),

          // Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildDetailCard(
                    context,
                    themeChange,
                    title: 'Route Details',
                    icon: Icons.route,
                    children: [
                      _buildDetailRow(
                        context,
                        themeChange,
                        icon: Icons.my_location,
                        label: 'Pickup',
                        value: offer.pickUpAddress ?? 'N/A',
                        iconColor: Colors.green,
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.only(left: 28.0),
                        child: Container(
                          width: 2,
                          height: 20,
                          color: themeChange.getThem() ? AppThemeData.grey600 : AppThemeData.grey300,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildDetailRow(
                        context,
                        themeChange,
                        icon: Icons.location_on,
                        label: 'Dropoff',
                        value: offer.dropAddress ?? 'N/A',
                        iconColor: Colors.red,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _buildDetailCard(
                    context,
                    themeChange,
                    title: 'Offer Information',
                    icon: Icons.local_offer_outlined,
                    children: [
                      _buildDetailRow(
                        context,
                        themeChange,
                        icon: Icons.attach_money,
                        label: 'Price Per Seat',
                        value: '\$${offer.pricePerSeat ?? 'N/A'}',
                      ),
                      const SizedBox(height: 12),
                      _buildDetailRow(
                        context,
                        themeChange,
                        icon: Icons.event_seat,
                        label: 'Total Seats Offered',
                        value: offer.totalSeat ?? 'N/A',
                      ),
                      const SizedBox(height: 12),
                      _buildDetailRow(
                        context,
                        themeChange,
                        icon: Icons.luggage,
                        label: 'Luggage Allowed',
                        value: offer.luggageAllowed == '1' ? 'Yes' : 'No', // Assuming '1' means Yes
                      ),
                      const SizedBox(height: 12),
                      _buildDetailRow(
                        context,
                        themeChange,
                        icon: Icons.woman,
                        label: 'Women Only',
                        value: (offer.womenOnly ?? false) ? 'Yes' : 'No',
                      ),
                      const SizedBox(height: 12),
                      _buildDetailRow(
                        context,
                        themeChange,
                        icon: Icons.verified_user,
                        label: 'Driver Verified',
                        value: (offer.driverVerify ?? false) ? 'Yes' : 'No',
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _buildDetailCard(
                    context,
                    themeChange,
                    title: 'Recurring Schedule',
                    icon: Icons.repeat,
                    children: [
                      if (offer.recurringDaysTime != null && offer.recurringDaysTime!.isNotEmpty)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: _buildRecurringDayTimeList(offer.recurringDaysTime!, context, themeChange),
                        )
                      else
                        Text(
                          'No recurring schedule specified.',
                          style: TextStyle(
                            fontSize: 14,
                            color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
          // Footer buttons
          Padding(
            padding: EdgeInsets.fromLTRB(24, 16, 24, MediaQuery.of(context).padding.bottom + 16),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      // Implement edit action if needed, or pass it from parent
                      Get.back(); // Close this sheet
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppThemeData.primary300,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 2,
                    ),
                    child: const Text('OK', style: TextStyle(fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailCard(BuildContext context, DarkThemeProvider themeChange,
      {required String title, required IconData icon, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: themeChange.getThem() ? AppThemeData.grey800 : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppThemeData.primary300, size: 24),
              const SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontFamily: AppThemeData.semiBold,
                  color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildDetailRow(BuildContext context, DarkThemeProvider themeChange,
      {required IconData icon, required String label, required String value, Color? iconColor}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: iconColor ?? (themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600), size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontFamily: AppThemeData.medium,
                  color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontFamily: AppThemeData.medium,
                  color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
String _formatTimeOfDayString(String timeOfDayString, BuildContext context) {
  final regex = RegExp(r'TimeOfDay\((\d{2}):(\d{2})\)');
  final match = regex.firstMatch(timeOfDayString);

  if (match != null && match.groupCount == 2) {
    final hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final time = TimeOfDay(hour: hour, minute: minute);
    return time.format(context);
  }
  return timeOfDayString; // Return original if parsing fails
}
  List<Widget> _buildRecurringDayTimeList(Map<String, String> recurringDays, BuildContext context, DarkThemeProvider themeChange) {
    final List<String> sortedDays = recurringDays.keys.toList()
      ..sort((a, b) {
        const dayOrder = {
          'Sunday': 0, 'Monday': 1, 'Tuesday': 2, 'Wednesday': 3,
          'Thursday': 4, 'Friday': 5, 'Saturday': 6
        };
        return (dayOrder[a] ?? 99).compareTo(dayOrder[b] ?? 99);
      });

    return sortedDays.map((day) {
      final time = recurringDays[day]!;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Row(
          children: [
            Icon(Icons.calendar_today, size: 16, color: AppThemeData.primary300.withOpacity(0.7)),
            const SizedBox(width: 8),
            Text(
              day,
              style: TextStyle(
                fontSize: 14,
                fontFamily: AppThemeData.medium,
                color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.access_time, size: 16, color: AppThemeData.primary300.withOpacity(0.7)),
            const SizedBox(width: 8),
            Text(
              _formatTimeOfDayString(time, context),
              style: TextStyle(
                fontSize: 14,
                fontFamily: AppThemeData.medium,
                color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
              ),
            ),
          ],
        ),
      );
    }).toList();
  }
}