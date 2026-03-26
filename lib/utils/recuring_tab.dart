import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/constant/show_toast_dialog.dart';
import 'package:poolmate/controller/home_controller.dart';
import 'package:poolmate/model/booking_model.dart';
import 'package:poolmate/model/recent_search_model.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:provider/provider.dart';
import 'package:poolmate/utils/dark_theme_provider.dart';
import 'package:intl/intl.dart';
import 'package:poolmate/app/offer_ride/widgets/recurring_ride_selector.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Enum to manage the type of recurring rides being viewed
enum RecurringRideType {
  requests,
  offers,
}

// Helper to format TimeOfDay(HH:mm) string to readable HH:mm AM/PM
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

// Helper to parse HH:mm AM/PM or HH:mm string back to TimeOfDay for DateTime conversion
TimeOfDay _parseTimeOfDayString(String timeString) {
  try {
    final format12Hour = DateFormat('h:mm a'); // e.g., 3:51 PM
    final format24Hour = DateFormat('HH:mm'); // e.g., 15:51

    try {
      DateTime parsed = format12Hour.parse(timeString);
      return TimeOfDay.fromDateTime(parsed);
    } catch (_) {
      DateTime parsed = format24Hour.parse(timeString);
      return TimeOfDay.fromDateTime(parsed);
    }
  } catch (e) {
    print("Error parsing time string '$timeString': $e, defaulting to TimeOfDay.now()");
    return TimeOfDay.now();
  }
}

class RecurringRidesScreen extends StatefulWidget {
  const RecurringRidesScreen({super.key});

  @override
  State<RecurringRidesScreen> createState() => _RecurringRidesScreenState();
}

class _RecurringRidesScreenState extends State<RecurringRidesScreen> {
  final HomeController _homeController = Get.find<HomeController>();
  final Rx<RecurringRideType> _selectedType = RecurringRideType.requests.obs;

  @override
  void initState() {
    super.initState();
    _fetchRides();
  }

  Future<void> _fetchRides() async {
    ShowToastDialog.showLoader("Loading...");
    await _homeController.fetchMyRecurringRideRequests();
    await _homeController.fetchMyRecurringRideOffers();
    ShowToastDialog.closeLoader();
  }

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);

    return Scaffold(
      backgroundColor: themeChange.getThem() ? AppThemeData.grey800 : AppThemeData.grey100,
      appBar: AppBar(
        title: const Text('My Recurring Rides'),
        backgroundColor: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
        foregroundColor: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchRides,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Obx(() => DropdownButtonFormField<RecurringRideType>(
                  value: _selectedType.value,
                  decoration: InputDecoration(
                    labelText: 'View',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: AppThemeData.primary300),
                    ),
                    filled: true,
                    fillColor: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
                  ),
                  dropdownColor: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
                  style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800),
                  items: const [
                    DropdownMenuItem(
                      value: RecurringRideType.requests,
                      child: Text('My Recurring Ride Requests'),
                    ),
                    DropdownMenuItem(
                      value: RecurringRideType.offers,
                      child: Text('My Recurring Ride Offers'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      _selectedType.value = value;
                    }
                  },
                )),
          ),
          Expanded(
            child: Obx(() {
              if (_selectedType.value == RecurringRideType.requests) {
                return _buildRecurringRequestsList(themeChange);
              } else {
                return _buildRecurringOffersList(themeChange);
              }
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildRecurringRequestsList(DarkThemeProvider themeChange) {
    if (_homeController.myRecurringRideRequests.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_note, size: 60, color: themeChange.getThem() ? AppThemeData.grey500 : AppThemeData.grey400),
            const SizedBox(height: 16),
            Text(
              'No recurring ride requests found.',
              style: TextStyle(
                color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600,
                fontSize: 16,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _homeController.myRecurringRideRequests.length,
      itemBuilder: (context, index) {
        final request = _homeController.myRecurringRideRequests[index];
        return InkWell( // Added InkWell for tapping
          onTap: () => _showRecurringRequestDetailsBottomSheet(request), // New details bottom sheet
          child: Card(
            color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
            margin: const EdgeInsets.symmetric(vertical: 8),
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(12.0), // Reduced padding
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'From: ${request.pickUpAddress ?? 'N/A'}',
                          style: TextStyle(
                            fontSize: 14,
                            fontFamily: AppThemeData.medium,
                            color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.arrow_right_alt, color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'To: ${request.dropAddress ?? 'N/A'}',
                          style: TextStyle(
                            fontSize: 14,
                            fontFamily: AppThemeData.medium,
                            color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Price: \$${request.userOfferedPrice ?? 'N/A'} | Passengers: ${request.person ?? '1'}',
                    style: TextStyle(
                      fontSize: 13,
                      color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (request.recurringDays != null && request.recurringDays!.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        WeekdayIndicator(
                          activeDays: request.recurringDays!,
                          themeChange: themeChange,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(Icons.access_time, size: 16, color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600),
                            const SizedBox(width: 8),
                            Text(
                              'Weekly at ${_formatTimeOfDayString(request.recurringDays!.values.first, context)}',
                              style: TextStyle(
                                fontSize: 14,
                                fontFamily: AppThemeData.medium,
                                color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => _showEditRideRequestBottomSheet(request),
                        child: Text('Edit', style: TextStyle(color: AppThemeData.primary300)),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () => _confirmDeleteRequest(request),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), // Smaller padding
                          minimumSize: Size.zero, // Remove default minimum size constraints
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap, // Shrink tap area
                        ),
                        child: const Text('Delete', style: TextStyle(fontSize: 13)), // Smaller font
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showRecurringRequestDetailsBottomSheet(RecentSearchModel request) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // Allows the sheet to take up more height
      backgroundColor: Colors.transparent, // For rounded corners effect
      builder: (context) => RecurringRequestDetailsBottomSheet(request: request),
    );
  }

  void _showRecurringOfferDetailsBottomSheet(BookingModel offer) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // Allows the sheet to take up more height
      backgroundColor: Colors.transparent, // For rounded corners effect
      builder: (context) => RecurringOfferDetailsBottomSheet(offer: offer),
    );
  }
  Widget _buildRecurringOffersList(DarkThemeProvider themeChange) {
    if (_homeController.myRecurringRideOffers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.directions_car, size: 60, color: themeChange.getThem() ? AppThemeData.grey500 : AppThemeData.grey400),
            const SizedBox(height: 16),
            Text(
              'No recurring ride offers found.',
              style: TextStyle(
                color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600,
                fontSize: 16,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _homeController.myRecurringRideOffers.length,
      itemBuilder: (context, index) {
        final offer = _homeController.myRecurringRideOffers[index];
        return InkWell( // Added InkWell for tapping
          onTap: () => _showRecurringOfferDetailsBottomSheet(offer), // New details bottom sheet
          child: Card(
            color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
            margin: const EdgeInsets.symmetric(vertical: 8),
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(12.0), // Reduced padding
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'From: ${offer.pickUpAddress ?? 'N/A'}',
                          style: TextStyle(
                            fontSize: 14,
                            fontFamily: AppThemeData.medium,
                            color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.arrow_right_alt, color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'To: ${offer.dropAddress ?? 'N/A'}',
                          style: TextStyle(
                            fontSize: 14,
                            fontFamily: AppThemeData.medium,
                            color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Price: \$${offer.pricePerSeat ?? 'N/A'}/seat | Seats: ${offer.totalSeat ?? 'N/A'}',
                    style: TextStyle(
                      fontSize: 13,
                      color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (offer.recurringDaysTime != null && offer.recurringDaysTime!.isNotEmpty)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        WeekdayIndicator(
                          activeDays: offer.recurringDaysTime!,
                          themeChange: themeChange,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(Icons.access_time, size: 16, color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600),
                            const SizedBox(width: 8),
                            Text(
                              'Weekly at ${_formatTimeOfDayString(offer.recurringDaysTime!.values.first, context)}',
                              style: TextStyle(
                                fontSize: 14,
                                fontFamily: AppThemeData.medium,
                                color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => _showEditRideOfferBottomSheet(offer),
                        child: Text('Edit', style: TextStyle(color: AppThemeData.primary300)),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () => _confirmDeleteOffer(offer),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), // Smaller padding
                          minimumSize: Size.zero, // Remove default minimum size constraints
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap, // Shrink tap area
                        ),
                        child: const Text('Delete', style: TextStyle(fontSize: 13)), // Smaller font
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // Helper for location rows (used in cards, can be reused in details bottom sheet)
  Widget _buildLocationRow({
    required IconData icon,
    required String label,
    required String value,
    required DarkThemeProvider themeChange,
    required Color iconColor,
    double iconSize = 20, // Added size parameter
    double fontSize = 14, // Added font size parameter
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: iconColor, size: iconSize),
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
                  fontSize: fontSize,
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


  void _confirmDeleteRequest(RecentSearchModel request) {
    Get.defaultDialog(
      title: "Delete Request",
      middleText: "Are you sure you want to delete this recurring ride request?",
      textConfirm: "Delete",
      textCancel: "Cancel",
      confirmTextColor: Colors.white,
      cancelTextColor: AppThemeData.primary300,
      buttonColor: Colors.red,
      onConfirm: () async {
        Get.back(); // Close dialog
        ShowToastDialog.showLoader("Deleting...");
        bool success = await _homeController.deleteMyRecurringRideRequest(request.id!);
        ShowToastDialog.closeLoader();
        if (success) {
          ShowToastDialog.showToast("Ride request deleted successfully!");
        } else {
          ShowToastDialog.showToast("Failed to delete ride request.");
        }
      },
    );
  }

  void _confirmDeleteOffer(BookingModel offer) {
    Get.defaultDialog(
      title: "Delete Offer",
      middleText: "Are you sure you want to delete this recurring ride offer?",
      textConfirm: "Delete",
      textCancel: "Cancel",
      confirmTextColor: Colors.white,
      cancelTextColor: AppThemeData.primary300,
      buttonColor: Colors.red,
      onConfirm: () async {
        Get.back(); // Close dialog
        ShowToastDialog.showLoader("Deleting...");
        bool success = await _homeController.deleteMyRecurringRideOffer(offer.id!);
        ShowToastDialog.closeLoader();
        if (success) {
          ShowToastDialog.showToast("Ride offer deleted successfully!");
        } else {
          ShowToastDialog.showToast("Failed to delete ride offer.");
        }
      },
    );
  }

  // --- Edit Bottom Sheets (unchanged from previous step, but included for completeness) ---

  Future<void> _showEditRideRequestBottomSheet(RecentSearchModel request) async {
    print("Editing request: ${request.toJson()}");
    RecentSearchModel editableRequest = RecentSearchModel.fromJson(request.toJson());
    bool isRecurring = editableRequest.isRecurringRide;
    Map<String, String> recurringDays = Map.from(editableRequest.recurringDays ?? {});
    print("Initial recurring days: $recurringDays");
    TextEditingController priceController = TextEditingController(text: editableRequest.userOfferedPrice?.toString());
    TextEditingController pickUpController = TextEditingController(text: editableRequest.pickUpAddress);
    TextEditingController dropController = TextEditingController(text: editableRequest.dropAddress);

    DateTime? initialDateTime;
    if (!isRecurring && editableRequest.requestedDate != null && editableRequest.requestedDateTime != null) {
      try {
        final datePart = DateFormat('MMMM dd,yyyy').parse(editableRequest.requestedDate!);
        final TimeOfDay timePart = _parseTimeOfDayString(editableRequest.requestedDateTime!);
        initialDateTime = DateTime(datePart.year, datePart.month, datePart.day, timePart.hour, timePart.minute);
      } catch (e) {
        print("Error parsing initial single ride date/time: $e");
        initialDateTime = DateTime.now();
      }
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            final themeChange = Provider.of<DarkThemeProvider>(context);

            return Container(
              height: MediaQuery.of(context).size.height * 0.9,
              decoration: BoxDecoration(
                color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 12),
                    height: 5,
                    width: 50,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2.5),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Edit Ride Request',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.close, color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextFormField(
                            controller: pickUpController,
                            readOnly: true, // Typically, addresses are not directly editable. Use a place picker.
                            onTap: () async {
                              // Example: Integrate GoogleMapSearchPlacesApi here if needed
                              // You'll need to pass pickUpLocation to the controller and update it.
                            },
                            decoration: InputDecoration(
                              labelText: 'Pickup Address',
                              labelStyle: TextStyle(color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600),
                              enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200)),
                              focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: AppThemeData.primary300)),
                            ),
                            style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: dropController,
                            readOnly: true, // Typically, addresses are not directly editable. Use a place picker.
                             onTap: () async {
                              // Example: Integrate GoogleMapSearchPlacesApi here if needed
                              // You'll need to pass dropLocation to the controller and update it.
                            },
                            decoration: InputDecoration(
                              labelText: 'Drop Address',
                              labelStyle: TextStyle(color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600),
                              enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200)),
                              focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: AppThemeData.primary300)),
                            ),
                            style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: priceController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Offered Price',
                              labelStyle: TextStyle(color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600),
                              enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200)),
                              focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: AppThemeData.primary300)),
                            ),
                            style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800),
                          ),
                          const SizedBox(height: 20),

                          // Recurring Ride Selector integration
                          Text(
                            'Ride Type:',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                            ),
                          ),
                          const SizedBox(height: 10),
                          RecurringRideSelector(
                            isRecurring: isRecurring,
                            recurringDays: recurringDays,
                            initialDateTime: initialDateTime, // Pass original single date/time
                            onSelection: (newIsRecurring, newDays, startDate, endDate, freq) {
                              setModalState(() {
                                isRecurring = newIsRecurring;
                                recurringDays = newDays;
                                // If switching to single, default initialDateTime
                                if (!newIsRecurring) {
                                   initialDateTime = initialDateTime ?? DateTime.now();
                                } else {
                                  initialDateTime = null; // Clear if now recurring
                                }
                              });
                            },
                          ),
                          const SizedBox(height: 20),

                          // Date & Time Picker for single ride (if not recurring)
                          if (!isRecurring)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Select Date & Time for Single Ride:',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w600,
                                    color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                InkWell(
                                  onTap: () async {
                                    final pickedDateTime = await showDatePicker(
                                      context: context,
                                      initialDate: initialDateTime ?? DateTime.now(),
                                      firstDate: DateTime.now(),
                                      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                                      builder: (context, child) {
                                        return Theme(
                                          data: ThemeData.light().copyWith(
                                            colorScheme: ColorScheme.light(
                                              primary: AppThemeData.primary300, // Header background color
                                              onPrimary: Colors.white, // Header text color
                                              onSurface: Colors.black, // Body text color
                                            ),
                                            textButtonTheme: TextButtonThemeData(
                                              style: TextButton.styleFrom(
                                                foregroundColor: AppThemeData.primary300, // Button text color
                                              ),
                                            ),
                                          ),
                                          child: child!,
                                        );
                                      },
                                    ).then((date) async {
                                      if (date != null) {
                                        final pickedTime = await showTimePicker(
                                          context: context,
                                          initialTime: initialDateTime != null ? TimeOfDay.fromDateTime(initialDateTime!) : TimeOfDay.now(),
                                          builder: (context, child) {
                                            return Theme(
                                              data: ThemeData.light().copyWith(
                                                colorScheme: ColorScheme.light(
                                                  primary: AppThemeData.primary300, // Header background color
                                                  onPrimary: Colors.white, // Header text color
                                                  onSurface: Colors.black, // Body text color
                                                ),
                                                textButtonTheme: TextButtonThemeData(
                                                  style: TextButton.styleFrom(
                                                    foregroundColor: AppThemeData.primary300, // Button text color
                                                  ),
                                                ),
                                              ),
                                              child: child!,
                                            );
                                          },
                                        );
                                        if (pickedTime != null) {
                                          return DateTime(date.year, date.month, date.day, pickedTime.hour, pickedTime.minute);
                                        }
                                      }
                                      return null;
                                    });

                                    if (pickedDateTime != null) {
                                      setModalState(() {
                                        initialDateTime = pickedDateTime;
                                      });
                                    }
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Colors.grey.shade300),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.calendar_today, color: AppThemeData.primary300),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            initialDateTime != null
                                                ? DateFormat('EEE dd MMMM , hh:mm aa').format(initialDateTime!)
                                                : 'Tap to select date & time'.tr,
                                            style: TextStyle(
                                              fontSize: 16,
                                              color: initialDateTime != null ? (themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800) : Colors.grey.shade600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 20),
                              ],
                            ),


                          // ... (other fields as needed)
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppThemeData.primary300,
                              side: BorderSide(color: AppThemeData.primary300),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              ShowToastDialog.showLoader("Updating...");
                              if (!isRecurring && initialDateTime == null) {
                                ShowToastDialog.closeLoader();
                                ShowToastDialog.showToast('Please select date and time for single ride.');
                                return;
                              }
                              if (isRecurring && recurringDays.isEmpty) {
                                ShowToastDialog.closeLoader();
                                ShowToastDialog.showToast('Please select at least one day for recurring ride.');
                                return;
                              }

                              // Create an updated RecentSearchModel
                              RecentSearchModel updatedRequest = RecentSearchModel(
                                id: editableRequest.id,
                                userId: editableRequest.userId,
                                pickUpAddress: pickUpController.text,
                                dropAddress: dropController.text,
                                // Assuming pickUpLocation and dropLocation are not directly edited here,
                                // or you'd integrate a place picker for them.
                                pickUpLocation: editableRequest.pickUpLocation,
                                dropLocation: editableRequest.dropLocation,
                                person: editableRequest.person, // Keep original or make editable
                                userOfferedPrice: priceController.text,
                                isRecurring: isRecurring,
                                recurringDays: recurringDays,
                                createdAt: editableRequest.createdAt,
                                hasOffered: editableRequest.hasOffered,
                              );

                              if (!isRecurring && initialDateTime != null) {
                                updatedRequest.requestedDate = DateFormat('MMMM dd,yyyy').format(initialDateTime!);
                                updatedRequest.requestedDateTime = TimeOfDay.fromDateTime(initialDateTime!).format(context);
                                updatedRequest.bookedDate = Timestamp.fromDate(initialDateTime!); // Update bookedDate for single rides
                              } else {
                                updatedRequest.requestedDate = 'Recurring';
                                updatedRequest.requestedDateTime = null; // Clear if it's now recurring
                                updatedRequest.bookedDate = null; // Clear bookedDate for recurring
                              }

                              bool success = await _homeController.updateMyRecurringRideRequest(updatedRequest);
                              ShowToastDialog.closeLoader();
                              Navigator.pop(context); // Close bottom sheet

                              if (success) {
                                ShowToastDialog.showToast("Ride request updated successfully!");
                              } else {
                                ShowToastDialog.showToast("Failed to update ride request.");
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppThemeData.primary300,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              elevation: 3,
                            ),
                            child: const Text('Save Changes'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showEditRideOfferBottomSheet(BookingModel offer) async {
    // Make a copy
    BookingModel editableOffer = BookingModel.fromJson(offer.toJson());

    // Initialize state
    bool isRecurring = editableOffer.isRecurringRide ?? false;
    Map<String, String> recurringDaysTime = Map.from(editableOffer.recurringDaysTime ?? {});
    TextEditingController pricePerSeatController = TextEditingController(text: editableOffer.pricePerSeat?.toString());
    TextEditingController totalSeatController = TextEditingController(text: editableOffer.totalSeat?.toString());
    TextEditingController pickUpController = TextEditingController(text: editableOffer.pickUpAddress);
    TextEditingController dropController = TextEditingController(text: editableOffer.dropAddress);

    // For single rides
    DateTime? initialDepartureDateTime;
    if (!isRecurring && editableOffer.departureDateTime != null) {
      initialDepartureDateTime = editableOffer.departureDateTime!.toDate();
    }


    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            final themeChange = Provider.of<DarkThemeProvider>(context);

            return Container(
              height: MediaQuery.of(context).size.height * 0.9,
              decoration: BoxDecoration(
                color: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 12),
                    height: 5,
                    width: 50,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2.5),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Edit Ride Offer',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.close, color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextFormField(
                            controller: pickUpController,
                            readOnly: true, // Addresses typically edited via place picker
                            onTap: () async {
                              // Implement GoogleMapSearchPlacesApi integration here
                              // Update editableOffer.pickupLocation and pickUpController.text
                            },
                            decoration: InputDecoration(
                              labelText: 'Pickup Address',
                              labelStyle: TextStyle(color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600),
                              enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200)),
                              focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: AppThemeData.primary300)),
                            ),
                            style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: dropController,
                            readOnly: true, // Addresses typically edited via place picker
                            onTap: () async {
                              // Implement GoogleMapSearchPlacesApi integration here
                              // Update editableOffer.dropLocation and dropController.text
                            },
                            decoration: InputDecoration(
                              labelText: 'Drop Address',
                              labelStyle: TextStyle(color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600),
                              enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200)),
                              focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: AppThemeData.primary300)),
                            ),
                            style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: pricePerSeatController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Price Per Seat',
                              labelStyle: TextStyle(color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600),
                              enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200)),
                              focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: AppThemeData.primary300)),
                            ),
                            style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: totalSeatController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'Total Seats',
                              labelStyle: TextStyle(color: themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey600),
                              enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey200)),
                              focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: AppThemeData.primary300)),
                            ),
                            style: TextStyle(color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800),
                          ),
                          const SizedBox(height: 20),

                          // Recurring Ride Selector integration
                          Text(
                            'Ride Type:',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                            ),
                          ),
                          const SizedBox(height: 10),
                          RecurringRideSelector(
                            isRecurring: isRecurring,
                            recurringDays: recurringDaysTime,
                            initialDateTime: initialDepartureDateTime, // Pass original single date/time
                            onSelection: (newIsRecurring, newDays, startDate, endDate, freq) {
                              setModalState(() {
                                isRecurring = newIsRecurring;
                                recurringDaysTime = newDays;
                                if (!newIsRecurring) {
                                  initialDepartureDateTime = initialDepartureDateTime ?? DateTime.now();
                                } else {
                                  initialDepartureDateTime = null;
                                }
                              });
                            },
                          ),
                          const SizedBox(height: 20),

                          // Date & Time Picker for single ride (if not recurring)
                          if (!isRecurring)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Select Departure Date & Time for Single Ride:',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w600,
                                    color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                InkWell(
                                  onTap: () async {
                                    final pickedDateTime = await showDatePicker(
                                      context: context,
                                      initialDate: initialDepartureDateTime ?? DateTime.now(),
                                      firstDate: DateTime.now(),
                                      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                                      builder: (context, child) {
                                        return Theme(
                                          data: ThemeData.light().copyWith(
                                            colorScheme: ColorScheme.light(
                                              primary: AppThemeData.primary300, // Header background color
                                              onPrimary: Colors.white, // Header text color
                                              onSurface: Colors.black, // Body text color
                                            ),
                                            textButtonTheme: TextButtonThemeData(
                                              style: TextButton.styleFrom(
                                                foregroundColor: AppThemeData.primary300, // Button text color
                                              ),
                                            ),
                                          ),
                                          child: child!,
                                        );
                                      },
                                    ).then((date) async {
                                      if (date != null) {
                                        final pickedTime = await showTimePicker(
                                          context: context,
                                          initialTime: initialDepartureDateTime != null ? TimeOfDay.fromDateTime(initialDepartureDateTime!) : TimeOfDay.now(),
                                          builder: (context, child) {
                                            return Theme(
                                              data: ThemeData.light().copyWith(
                                                colorScheme: ColorScheme.light(
                                                  primary: AppThemeData.primary300, // Header background color
                                                  onPrimary: Colors.white, // Header text color
                                                  onSurface: Colors.black, // Body text color
                                                ),
                                                textButtonTheme: TextButtonThemeData(
                                                  style: TextButton.styleFrom(
                                                    foregroundColor: AppThemeData.primary300, // Button text color
                                                  ),
                                                ),
                                              ),
                                              child: child!,
                                            );
                                          },
                                        );
                                        if (pickedTime != null) {
                                          return DateTime(date.year, date.month, date.day, pickedTime.hour, pickedTime.minute);
                                        }
                                      }
                                      return null;
                                    });
                                    if (pickedDateTime != null) {
                                      setModalState(() {
                                        initialDepartureDateTime = pickedDateTime;
                                      });
                                    }
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Colors.grey.shade300),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.calendar_today, color: AppThemeData.primary300),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            initialDepartureDateTime != null
                                                ? DateFormat('EEE dd MMMM , hh:mm aa').format(initialDepartureDateTime!)
                                                : 'Tap to select date & time'.tr,
                                            style: TextStyle(
                                              fontSize: 16,
                                              color: initialDepartureDateTime != null ? (themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800) : Colors.grey.shade600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 20),
                              ],
                            ),


                          // ... (other offer-specific fields if needed: luggage, women-only, etc.)
                          // For complex fields like VehicleInformation, you might need a dedicated sub-widget
                          // or simplify the editing for recurring rides.
                          // This example assumes you'll manually manage editing complex sub-models if necessary.
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppThemeData.primary300,
                              side: BorderSide(color: AppThemeData.primary300),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              ShowToastDialog.showLoader("Updating...");
                              if (!isRecurring && initialDepartureDateTime == null) {
                                ShowToastDialog.closeLoader();
                                ShowToastDialog.showToast('Please select departure date and time.');
                                return;
                              }
                              if (isRecurring && recurringDaysTime.isEmpty) {
                                ShowToastDialog.closeLoader();
                                ShowToastDialog.showToast('Please select at least one day for recurring ride.');
                                return;
                              }

                              // Create an updated BookingModel
                              BookingModel updatedOffer = BookingModel(
                                id: editableOffer.id,
                                createdBy: editableOffer.createdBy,
                                pickUpAddress: pickUpController.text,
                                dropAddress: dropController.text,
                                pickupLocation: editableOffer.pickupLocation, // Assuming not edited via text fields
                                dropLocation: editableOffer.dropLocation,     // Assuming not edited via text fields
                                pricePerSeat: pricePerSeatController.text,
                                totalSeat: totalSeatController.text,
                                isRecurringRide: isRecurring,
                                recurringDaysTime: recurringDaysTime,
                                // Copy other fields that are not edited
                                status: editableOffer.status,
                                bookedSeat: editableOffer.bookedSeat,
                                distance: editableOffer.distance,
                                estimatedTime: editableOffer.estimatedTime,
                                luggageAllowed: editableOffer.luggageAllowed,
                                bookedUserId: editableOffer.bookedUserId,
                                cancelledUserId: editableOffer.cancelledUserId,
                                stopOver: editableOffer.stopOver,
                                stopOverList: editableOffer.stopOverList,
                                vehicleInformation: editableOffer.vehicleInformation,
                                travelPreference: editableOffer.travelPreference,
                                womenOnly: editableOffer.womenOnly,
                                driverVerify: editableOffer.driverVerify,
                                twoPassengerMaxInBack: editableOffer.twoPassengerMaxInBack,
                                publish: editableOffer.publish,
                                driverLocation: editableOffer.driverLocation,
                                isDriverLocationSharing: editableOffer.isDriverLocationSharing,
                                createdAt: editableOffer.createdAt,
                              );

                              if (!isRecurring && initialDepartureDateTime != null) {
                                updatedOffer.departureDateTime = Timestamp.fromDate(initialDepartureDateTime!);
                              } else {
                                updatedOffer.departureDateTime = null; // Clear if now recurring
                              }

                              bool success = await _homeController.updateMyRecurringRideOffer(updatedOffer);
                              ShowToastDialog.closeLoader();
                              Navigator.pop(context); // Close bottom sheet

                              if (success) {
                                ShowToastDialog.showToast("Ride offer updated successfully!");
                              } else {
                                ShowToastDialog.showToast("Failed to update ride offer.");
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppThemeData.primary300,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              elevation: 3,
                            ),
                            child: const Text('Save Changes'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class RecurringRequestDetailsBottomSheet extends StatelessWidget {
  final RecentSearchModel request;

  const RecurringRequestDetailsBottomSheet({
    Key? key,
    required this.request,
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
                        'Recurring Ride Request',
                        style: TextStyle(
                          fontSize: 20,
                          fontFamily: AppThemeData.bold,
                          color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'ID: ${request.id?.substring(0, 8)}...',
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
                        value: request.pickUpAddress ?? 'N/A',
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
                        value: request.dropAddress ?? 'N/A',
                        iconColor: Colors.red,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _buildDetailCard(
                    context,
                    themeChange,
                    title: 'Request Information',
                    icon: Icons.info_outline,
                    children: [
                      _buildDetailRow(
                        context,
                        themeChange,
                        icon: Icons.attach_money,
                        label: 'Offered Price',
                        value: '\$${request.userOfferedPrice ?? 'N/A'}',
                      ),
                      const SizedBox(height: 12),
                      _buildDetailRow(
                        context,
                        themeChange,
                        icon: Icons.people,
                        label: 'Number of Passengers',
                        value: request.person ?? '1',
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
                      if (request.recurringDays != null && request.recurringDays!.isNotEmpty)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: _buildRecurringDayTimeList(request.recurringDays!, context, themeChange),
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
                    icon: Icons.info_outline,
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
                        icon: Icons.people,
                        label: 'Total Seats',
                        value: offer.totalSeat ?? '1',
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



class WeekdayIndicator extends StatelessWidget {
  final Map<String, String> activeDays;
  final DarkThemeProvider themeChange;

  const WeekdayIndicator({
    Key? key,
    required this.activeDays,
    required this.themeChange,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Using two-letter abbreviations for clarity
    final dayMap = {
      'Monday': 'Mo',
      'Tuesday': 'Tu',
      'Wednesday': 'We',
      'Thursday': 'Th',
      'Friday': 'Fr',
      'Saturday': 'Sa',
      'Sunday': 'Su'
    };
    
    // The order of days to be displayed
    final weekDaysInOrder = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween, // Distributes days evenly
      children: weekDaysInOrder.map((dayName) {
        final isActive = activeDays.containsKey(dayName);
        final abbreviation = dayMap[dayName]!;

        return Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            // Use blue color if active, otherwise transparent/neutral
            color: isActive ? AppThemeData.primary300 : Colors.transparent,
            shape: BoxShape.circle,
            // Show a border for inactive days to maintain the shape
            border: Border.all(
              color: isActive ? AppThemeData.primary300 : (themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey300)
            )
          ),
          child: Center(
            child: Text(
              abbreviation,
              style: TextStyle(
                // Use white text for active days, grey for inactive
                color: isActive ? Colors.white : (themeChange.getThem() ? AppThemeData.grey400 : AppThemeData.grey500),
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                fontSize: 12,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}