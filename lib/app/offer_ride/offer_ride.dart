import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:poolmate/app/offer_ride/offerUtils.dart';
import 'package:poolmate/app/offer_ride/ride_details_bottomsheet.dart';
import 'package:poolmate/app/publisher_profile/publisher_profile_screen.dart';
import 'package:poolmate/app/wallet_screen/select_payment_method_screen.dart';
import 'package:poolmate/constant/show_toast_dialog.dart';
import 'package:poolmate/controller/booking_deatils_controller.dart';
import 'package:poolmate/controller/offer_ride_controller.dart';
import 'package:poolmate/model/map/geometry.dart';
import 'package:poolmate/model/offer_ride_model.dart';
import 'package:poolmate/model/booking_model.dart';
import 'package:poolmate/model/stop_over_model.dart';
import 'package:poolmate/model/vehicle_type_model.dart';
import 'package:poolmate/utils/fire_store_utils.dart';
import 'package:provider/provider.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:poolmate/utils/dark_theme_provider.dart';
import 'package:intl/intl.dart';

enum SortOption {
  priceLowToHigh,
  departureTime,
  driverRating,
}

enum SeatsFilter {
  any,
  onePlus,
  twoPlus,
  threePlus,
  fourPlus,
}


class OfferedRidesScreen extends StatefulWidget {
  final String userId;
  final String viewType; // "toUser", "byDriver", or "byRide"
  final String? rideId;

  const OfferedRidesScreen({
    Key? key,
    required this.userId,
    required this.viewType,
    this.rideId,
  }) : super(key: key);

  @override
  State<OfferedRidesScreen> createState() => _OfferedRidesScreenState();
}

class _OfferedRidesScreenState extends State<OfferedRidesScreen> {
  BookingModel? bookingData;
  bool isLoadingBooking = false;
  BookingDetailsController bookcontroller = Get.put(BookingDetailsController());

  SortOption selectedSort = SortOption.departureTime;
  SeatsFilter selectedSeatsFilter = SeatsFilter.any;
  
  bool showFilters = false;
List<VehicleTypeModel> vehicleTypeList = [];
VehicleTypeModel? selectedVehicleTypeModel;

  @override
  void initState() {
    super.initState();
      _loadVehicleTypes();
  }

Future<void> _loadVehicleTypes() async {
  final fetchedTypes = await FireStoreUtils.getVehicleType();
  if (fetchedTypes != null && mounted) {
    setState(() {
      vehicleTypeList = [
        VehicleTypeModel(name: "Any Vehicle"), // Add this as first option
        ...fetchedTypes,
      ];
    });
  }
}
// In offer_ride.dart

Future<void> _fetchBookingData(String rideId) async {
  setState(() {
    isLoadingBooking = true;
  });

  try {
    // MODIFIED: FireStoreUtils.getBookingById should now return a single BookingModel or null
    // Assuming FireStoreUtils.getBookingById is fetching a single booking by its ID.
    // If it's intended to return a list, then FireStoreUtils needs to be adjusted.
    // For this fix, we assume it's meant to fetch a single object.
    BookingModel? fetchedBooking = await FireStoreUtils.getBookingById(rideId);

    if (fetchedBooking != null) { // MODIFIED: Check if the single object is not null
      setState(() {
        bookingData = fetchedBooking; // Assign the single fetched booking
        isLoadingBooking = false;
      });

      print("✅ Latest Booking Data: ${bookingData?.toJson()}");
    } else {
      print("ℹ️ No booking found for rideId: $rideId");
      setState(() {
        bookingData = null;
        isLoadingBooking = false;
      });
    }
  } catch (e) {
    print('❌ Error fetching booking data: $e');
    setState(() {
      isLoadingBooking = false;
    });
  }
}

 // Replace your _getSortedAndFilteredRides method with this updated version:

List<OfferedRideModel> _getSortedAndFilteredRides(
    OfferedRideController controller) {
  List<OfferedRideModel> rides = widget.viewType == "byDriver"
      ? controller.offeredRidesbyDriver
      : controller.offeredRides;

  print("Initial ride count: ${rides.length}");
  print("Selected seats filter: $selectedSeatsFilter");
  print("Selected vehicle type: ${selectedVehicleTypeModel?.name}");
  print("Start time: $filterStartTime");
  print("End time: $filterEndTime");

  List<OfferedRideModel> filteredRides = rides.where((ride) {
    // Log ride data
    print("Evaluating ride: ${ride.id}");

    // Seats filter
    if (selectedSeatsFilter != SeatsFilter.any) {
      int availableSeats = int.tryParse(ride.passengerCount) ?? 1;
      int requiredSeats = _getRequiredSeats(selectedSeatsFilter);
      if (availableSeats < requiredSeats) {
        print("❌ Filtered out due to seats: $availableSeats < $requiredSeats");
        return false;
      }
    }

    // Vehicle type filter - IMPROVED VERSION
    if (selectedVehicleTypeModel != null &&
        selectedVehicleTypeModel!.name != null &&
        selectedVehicleTypeModel!.name != "Any Vehicle") {
      
      final rideVehicleType = ride.vehicleInformation?.vehicleType?.name ?? '';
      final selectedVehicleType = selectedVehicleTypeModel!.name ?? '';
      
      // Debug logging
      print("🚗 Vehicle type comparison:");
      print("   Ride vehicle type: '$rideVehicleType'");
      print("   Selected vehicle type: '$selectedVehicleType'");
      
      // Case-insensitive comparison with whitespace trimming
      final rideTypeNormalized = rideVehicleType.trim();
      final selectedTypeNormalized = selectedVehicleType.trim();
      
      print("   Normalized ride type: '$rideTypeNormalized'");
      print("   Normalized selected type: '$selectedTypeNormalized'");
      
      if (rideTypeNormalized != selectedTypeNormalized) {
        print("❌ Filtered out due to vehicle type mismatch");
        return false;
      } else {
        print("✅ Vehicle type match found");
      }
    }

    // Departure time filter
    if (filterStartTime != null &&
        filterEndTime != null &&
        ride.createdAt != null) {
      DateTime rideTime = ride.createdAt!.toDate();
      if (rideTime.isBefore(filterStartTime!) ||
          rideTime.isAfter(filterEndTime!)) {
        print(
            "❌ Filtered out due to time: rideTime=$rideTime not in [$filterStartTime - $filterEndTime]");
        return false;
      }
    }

    print("✅ Ride passed all filters: ${ride.id}");
    return true;
  }).toList();

  print("Filtered ride count: ${filteredRides.length}");

  // Debug: Print all vehicle types in your data
  print("🔍 All vehicle types in data:");
  for (var ride in rides) {
    final vehicleType = ride.vehicleInformation?.vehicleType?.name ?? 'N/A';
    print("   Ride ${ride.id}: '$vehicleType'");
  }

  // Debug: Print all available vehicle types in dropdown
  print("🔍 All vehicle types in dropdown:");
  for (var vehicleType in vehicleTypeList) {
    print("   Dropdown option: '${vehicleType.name}'");
  }

  // Sorting
  filteredRides.sort((a, b) {
    switch (selectedSort) {
      case SortOption.priceLowToHigh:
        double priceA = double.tryParse(a.price?.toString() ?? '0') ?? 0;
        double priceB = double.tryParse(b.price?.toString() ?? '0') ?? 0;
        return priceA.compareTo(priceB);

      case SortOption.departureTime:
        DateTime timeA = a.createdAt?.toDate() ?? DateTime.now();
        DateTime timeB = b.createdAt?.toDate() ?? DateTime.now();
        return timeA.compareTo(timeB);

      case SortOption.driverRating:
        return 0; // Placeholder
    }
  });

  return filteredRides;
}
  int _getRequiredSeats(SeatsFilter filter) {
    switch (filter) {
      case SeatsFilter.onePlus:
        return 1;
      case SeatsFilter.twoPlus:
        return 2;
      case SeatsFilter.threePlus:
        return 3;
      case SeatsFilter.fourPlus:
        return 4;
      default:
        return 0;
    }
  }

  String _getSortDisplayText(SortOption option) {
    switch (option) {
      case SortOption.priceLowToHigh:
        return "Price (Low → High)";
      case SortOption.departureTime:
        return "Departure Time";
      case SortOption.driverRating:
        return "Driver Rating";
    }
  }

  String _getSeatsFilterText(SeatsFilter filter) {
    switch (filter) {
      case SeatsFilter.any:
        return "Any Seats";
      case SeatsFilter.onePlus:
        return "1+ Seats";
      case SeatsFilter.twoPlus:
        return "2+ Seats";
      case SeatsFilter.threePlus:
        return "3+ Seats";
      case SeatsFilter.fourPlus:
        return "4+ Seats";
    }
  }

  DateTime? filterStartTime;
  DateTime? filterEndTime;

  void _showFilterBottomSheet(BuildContext context, dynamic themeChange) {
    final Color backgroundColor =
        themeChange.getThem() ? AppThemeData.grey800 : Colors.white;
    final Color textColor =
        themeChange.getThem() ? AppThemeData.warning50 : AppThemeData.grey900;
    final Color subtitleColor =
        themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600;

    // Temporary filter values
    SeatsFilter tempSeatsFilter = selectedSeatsFilter;
    dynamic tempVehicleType = selectedVehicleTypeModel;
    DateTime? tempStartTime = filterStartTime;
    DateTime? tempEndTime = filterEndTime;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          height: MediaQuery.of(context).size.height * 0.75,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: subtitleColor.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Header
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Row(
                  children: [
                    Text(
                      'Filters',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const Spacer(),
                  if (tempSeatsFilter != SeatsFilter.any ||
    (selectedVehicleTypeModel != null && selectedVehicleTypeModel!.name != "Any Vehicle") ||
    tempStartTime != null ||
    tempEndTime != null)
  TextButton(
    onPressed: () {
      setModalState(() {
        tempSeatsFilter = SeatsFilter.any;
        tempVehicleType = null; // Fix: Set to null instead of the incorrect logic
        tempStartTime = null;
        tempEndTime = null;
      });
    },
    child: Text(
      'Clear All',
      style: TextStyle(
        color: AppThemeData.primary300,
        fontWeight: FontWeight.w600,
      ),
    ),
  ),
                  ],
                ),
              ),

              const Divider(height: 1),

              // Filter content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                           buildFilterSection(
  title: 'Seats Available',
  child: buildSeatsAvailableDropdown(
    tempSeatsFilter: tempSeatsFilter,
    isDarkTheme: themeChange.getThem(),
    onChanged: (val) => setModalState(() => tempSeatsFilter = val!),
  ),
  textColor: textColor,
),

SizedBox(height: 12),
                      // Seats Available Section
             buildVehicleTypeDropdown(
  vehicleTypeList: vehicleTypeList,
  tempVehicleType: tempVehicleType,
  isDarkTheme: themeChange.getThem(),
  onChanged: (val) => setModalState(() => tempVehicleType = val),
),
      //  const SizedBox(height: 12),

                      // Vehicle Type Section
//                       buildFilterSection(
//                         title: 'Vehicle Type',
//                         child: DropdownButtonFormField<VehicleTypeModel>(
//   value: selectedVehicleTypeModel,
//   decoration: InputDecoration(
//     border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
//     contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
//     filled: true,
//     fillColor: themeChange.getThem() ? AppThemeData.grey700 : AppThemeData.grey50,
//   ),
//   items: vehicleTypeList.map((typeModel) {
//     return DropdownMenuItem(
//       value: typeModel,
//       child: Text(typeModel.name ?? 'Unknown'),
//     );
//   }).toList(),
//   onChanged: (val) => setModalState(() => selectedVehicleTypeModel = val),
// ),
//  textColor: textColor,
//                       ),

                      const SizedBox(height: 12),

                      // Departure Time Section
                      buildFilterSection(
                        title: 'Departure Time',
                        child: Column(
                          children: [
                            // Departure From
                            GestureDetector(
                              onTap: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: tempStartTime ?? DateTime.now(),
                                  firstDate: DateTime.now(),
                                  lastDate: DateTime.now()
                                      .add(const Duration(days: 30)),
                                );
                                if (picked != null) {
                                  final time = await showTimePicker(
                                    context: context,
                                    initialTime: tempStartTime != null
                                        ? TimeOfDay.fromDateTime(tempStartTime!)
                                        : TimeOfDay.now(),
                                  );
                                  if (time != null) {
                                    setModalState(() {
                                      tempStartTime = DateTime(
                                        picked.year,
                                        picked.month,
                                        picked.day,
                                        time.hour,
                                        time.minute,
                                      );
                                    });
                                  }
                                }
                              },
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 16),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                      color: subtitleColor.withOpacity(0.3)),
                                  borderRadius: BorderRadius.circular(12),
                                  color: themeChange.getThem()
                                      ? AppThemeData.grey700
                                      : AppThemeData.grey50,
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.schedule,
                                        color: subtitleColor, size: 20),
                                    const SizedBox(width: 12),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'From',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: subtitleColor,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        Text(
                                          tempStartTime != null
                                              ? DateFormat(
                                                      'MMM dd, yyyy - HH:mm')
                                                  .format(tempStartTime!)
                                              : 'Select departure time',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: tempStartTime != null
                                                ? textColor
                                                : subtitleColor,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Spacer(),
                                    if (tempStartTime != null)
                                      GestureDetector(
                                        onTap: () => setModalState(
                                            () => tempStartTime = null),
                                        child: Icon(Icons.clear,
                                            color: subtitleColor, size: 20),
                                      ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 12),

                            // Departure To
                            GestureDetector(
                              onTap: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: tempEndTime ?? DateTime.now(),
                                  firstDate: DateTime.now(),
                                  lastDate: DateTime.now()
                                      .add(const Duration(days: 30)),
                                );
                                if (picked != null) {
                                  final time = await showTimePicker(
                                    context: context,
                                    initialTime: tempEndTime != null
                                        ? TimeOfDay.fromDateTime(tempEndTime!)
                                        : TimeOfDay.now(),
                                  );
                                  if (time != null) {
                                    setModalState(() {
                                      tempEndTime = DateTime(
                                        picked.year,
                                        picked.month,
                                        picked.day,
                                        time.hour,
                                        time.minute,
                                      );
                                    });
                                  }
                                }
                              },
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 16),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                      color: subtitleColor.withOpacity(0.3)),
                                  borderRadius: BorderRadius.circular(12),
                                  color: themeChange.getThem()
                                      ? AppThemeData.grey700
                                      : AppThemeData.grey50,
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.schedule,
                                        color: subtitleColor, size: 20),
                                    const SizedBox(width: 12),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'To',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: subtitleColor,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        Text(
                                          tempEndTime != null
                                              ? DateFormat(
                                                      'MMM dd, yyyy - HH:mm')
                                                  .format(tempEndTime!)
                                              : 'Select departure time',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: tempEndTime != null
                                                ? textColor
                                                : subtitleColor,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Spacer(),
                                    if (tempEndTime != null)
                                      GestureDetector(
                                        onTap: () => setModalState(
                                            () => tempEndTime = null),
                                        child: Icon(Icons.clear,
                                            color: subtitleColor, size: 20),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        textColor: textColor,
                      ),

                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),

              // Bottom buttons
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: backgroundColor,
                  border: Border(
                    top: BorderSide(
                      color: subtitleColor.withOpacity(0.2),
                      width: 1,
                    ),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            side: BorderSide(color: AppThemeData.primary300),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'Cancel',
                            style: TextStyle(
                              color: AppThemeData.primary300,
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
  onPressed: () {
    setState(() {
      selectedSeatsFilter = tempSeatsFilter;
      selectedVehicleTypeModel = tempVehicleType; // Fix: Properly assign tempVehicleType
      filterStartTime = tempStartTime;
      filterEndTime = tempEndTime;
    });
    Navigator.pop(context);
  },
  style: ElevatedButton.styleFrom(
    backgroundColor: AppThemeData.primary300,
    padding: const EdgeInsets.symmetric(vertical: 16),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    ),
    elevation: 0,
  ),
  child: const Text(
    'Apply Filters',
    style: TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.w600,
      fontSize: 16,
    ),
  ),
),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

Widget buildSeatsAvailableDropdown({
  required SeatsFilter? tempSeatsFilter,
  required void Function(SeatsFilter?) onChanged,
  required bool isDarkTheme,
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Text(
        //   'Seats Available',
        //   style: TextStyle(
        //     fontSize: 16,
        //     fontWeight: FontWeight.w600,
        //     color: isDarkTheme ? Colors.white : Colors.black87,
        //   ),
        // ),
        // const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: isDarkTheme ? AppThemeData.grey700 : AppThemeData.grey50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<SeatsFilter>(
              menuWidth: Get.width * 0.8,
              alignment: AlignmentDirectional.bottomStart,
              value: tempSeatsFilter ?? SeatsFilter.values.first,
              isExpanded: true,
              borderRadius: BorderRadius.circular(12),
              dropdownColor: isDarkTheme ? AppThemeData.grey700 : Colors.white,
              items: SeatsFilter.values.map((filter) {
                return DropdownMenuItem<SeatsFilter>(
                  value: filter,
                  child: Text(_getSeatsFilterText(filter)),
                );
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    ),
  );
}


  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    dynamic userId1 = FireStoreUtils.getCurrentUid();
    return GetX<OfferedRideController>(
      init: OfferedRideController(),
      builder: (controller) {
        return Scaffold(
          floatingActionButton: FloatingActionButton(
            onPressed: () => _showFilterBottomSheet(context, themeChange),
            backgroundColor: AppThemeData.primary300,
            child: Icon(
              Icons.tune,
              color: Colors.white,
            ),
            tooltip: 'Filter Rides',
          ),
          backgroundColor: Colors.transparent,
          body: Column(
            children: [
              // Show booking info if available
              if (bookingData != null && widget.viewType == "byRide")
                _buildBookingInfoCard(themeChange),

              // Show loading indicator for booking
              if (isLoadingBooking && widget.rideId != null)
                Container(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        "Loading booking details...",
                        style: TextStyle(
                          color: themeChange.getThem()
                              ? AppThemeData.grey300
                              : AppThemeData.grey600,
                          fontFamily: AppThemeData.regular,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),

              // Sort and Filter Section
              // if (!controller.isLoading.value &&
              //     (widget.viewType == "toUser" ||
              //         widget.viewType == "byDriver") &&
              //     ((widget.viewType == "toUser" &&
              //             controller.offeredRides.isNotEmpty) ||
              //         (widget.viewType == "byDriver" &&
              //             controller.offeredRidesbyDriver.isNotEmpty)))
                // _buildSortAndFilterSection(themeChange),

                // Main content
            Expanded(
              child: controller.isLoading.value
                  ? Center(child: Constant.loader())
                  : _buildMainContent(controller, themeChange),
            ), ],
          ),
        );
      },
    );
  }
Widget _buildMainContent(OfferedRideController controller, dynamic themeChange) {
  switch (widget.viewType) {
    case "toUser":
      print("DEBUG: toUser - offeredRides count: ${controller.offeredRides.length}");
      return controller.offeredRides.isEmpty
          ? buildEmptyView(context, themeChange, widget.viewType)
          : _buildOfferedRidesList(controller, themeChange);
          
    case "byDriver":
      print("DEBUG: byDriver - offeredRidesbyDriver count: ${controller.offeredRidesbyDriver.length}");
      return controller.offeredRidesbyDriver.isEmpty
          ? buildEmptyView(context, themeChange, widget.viewType)
          : _buildOfferedRidesList(controller, themeChange);
          
    case "byRide":
      print("DEBUG: byRide case");
      return buildEmptyView(context, themeChange, widget.viewType);
      
    default:
      print("DEBUG: default case - viewType: ${widget.viewType}");
      return buildEmptyView(context, themeChange, widget.viewType);
  }
}
  Widget _buildBookingInfoCard(dynamic themeChange) {
    final Color cardColor =
        themeChange.getThem() ? AppThemeData.grey800 : Colors.white;

    final Color textColor =
        themeChange.getThem() ? AppThemeData.warning50 : AppThemeData.grey900;

    final Color subtitleColor =
        themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600;

    return Container(
      margin: const EdgeInsets.all(16),
      child: Card(
        elevation: 2,
        color: cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.bookmark,
                    color: AppThemeData.primary300,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    "Booking Details",
                    style: TextStyle(
                      color: textColor,
                      fontFamily: AppThemeData.semiBold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Booking info
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Booking ID",
                        style: TextStyle(
                          color: subtitleColor,
                          fontFamily: AppThemeData.regular,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        bookingData?.id ?? "N/A",
                        style: TextStyle(
                          color: textColor,
                          fontFamily: AppThemeData.medium,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        "Status",
                        style: TextStyle(
                          color: subtitleColor,
                          fontFamily: AppThemeData.regular,
                          fontSize: 12,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: getBookingStatusColor(bookingData?.status),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          bookingData?.status?.toUpperCase() ?? "UNKNOWN",
                          style: TextStyle(
                            color: Colors.white,
                            fontFamily: AppThemeData.medium,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              if (bookingData?.departureDateTime != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      Icons.schedule,
                      color: subtitleColor,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "Departure: ${DateFormat('MMM dd, yyyy HH:mm').format(bookingData!.departureDateTime!.toDate())}",
                      style: TextStyle(
                        color: textColor,
                        fontFamily: AppThemeData.regular,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOfferedRidesList(
    OfferedRideController controller, dynamic themeChange) {
  // Get sorted and filtered rides
  List<OfferedRideModel> filteredRides =
      _getSortedAndFilteredRides(controller);

  if (filteredRides.isEmpty) {
    // Check if this is because of filters or no rides at all
    List<OfferedRideModel> allRides = widget.viewType == "byDriver"
        ? controller.offeredRidesbyDriver
        : controller.offeredRides;
    
    if (allRides.isEmpty) {
      // No rides at all - show general empty state
      return buildEmptyView(context, themeChange, widget.viewType);
    } else {
      // Rides exist but filtered out - show filter-specific message
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.filter_list_off,
              size: 64,
              color: themeChange.getThem()
                  ? AppThemeData.grey300
                  : AppThemeData.grey600,
            ),
            const SizedBox(height: 16),
            Text(
              "No rides match your filters",
              style: TextStyle(
                color: themeChange.getThem()
                    ? AppThemeData.warning50
                    : AppThemeData.grey900,
                fontFamily: AppThemeData.semiBold,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Try adjusting your filter settings",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: themeChange.getThem()
                    ? AppThemeData.grey300
                    : AppThemeData.grey600,
                fontFamily: AppThemeData.regular,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  selectedSeatsFilter = SeatsFilter.any;
                  selectedVehicleTypeModel = null;
                  filterStartTime = null;
                  filterEndTime = null;
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppThemeData.primary300,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              icon: Icon(Icons.clear_all, size: 20),
              label: Text(
                "Clear All Filters",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }
  }

  return Padding(
    padding: const EdgeInsets.only(bottom:50.0),
    child: ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 0),
      itemCount: filteredRides.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        return _buildOfferedRideCard(
          filteredRides[index],
          controller,
          themeChange,
        );
      },
    ),
  );
}
  Widget _buildOfferedRideCard(
    OfferedRideModel ride,
    OfferedRideController controller,
    dynamic themeChange,
  ) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
      elevation: 1,
      color: getCardColor(themeChange),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: InkWell(
        onTap: () => showRideDetails(ride),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              buildRideHeader(ride, themeChange),
              const SizedBox(height: 12),
              _buildRouteSection(ride, themeChange),
              const SizedBox(height: 12),
              buildDriverInfoSection(ride, themeChange),
              if (_shouldShowActionButtons(ride)) ...[
                const SizedBox(height: 16),
                _buildActionButtons(ride, controller),
              ],
              if (_shouldShowStatusBadge(ride)) ...[
                const SizedBox(height: 12),
                _buildStatusSection(ride),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRouteSection(OfferedRideModel ride, dynamic themeChange) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppThemeData.primary300,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: RichText(
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            text: TextSpan(
              children: [
                TextSpan(
                  text: truncateLocation(ride.pickUpAddress),
                  style: TextStyle(
                    color: getTextColor(themeChange),
                    fontFamily: AppThemeData.medium,
                    fontSize: 13,
                  ),
                ),
                TextSpan(
                  text: ' → ',
                  style: TextStyle(
                    color: getSubtitleColor(themeChange),
                    fontFamily: AppThemeData.regular,
                    fontSize: 13,
                  ),
                ),
                TextSpan(
                  text: truncateLocation(ride.dropAddress),
                  style: TextStyle(
                    color: getTextColor(themeChange),
                    fontFamily: AppThemeData.medium,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
  
  Widget _buildActionButtons(
      OfferedRideModel ride, OfferedRideController controller) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        _buildRejectButton(ride, controller),
        const SizedBox(width: 12),
        _buildAcceptButton(ride, controller),
      ],
    );
  }
// Reject button
  Widget _buildRejectButton(
      OfferedRideModel ride, OfferedRideController controller) {
    return OutlinedButton.icon(
      onPressed: () => handleRejectOffer(ride, controller),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.red[600],
        side: BorderSide(color: Colors.red[300]!, width: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      icon: Icon(Icons.close, size: 16),
      label: const Text(
        "Reject",
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

// Accept button
  Widget _buildAcceptButton(
      OfferedRideModel ride, OfferedRideController controller) {
    return ElevatedButton.icon(
      onPressed: () async {
        await _handleAcceptOffer(ride, controller);
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: AppThemeData.primary300,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        elevation: 2,
      ),
      icon: Icon(Icons.check, size: 16),
      label: const Text(
        "Accept",
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

// Status section for non-pending rides
  Widget _buildStatusSection(OfferedRideModel ride) {
    return Align(
      alignment: Alignment.centerRight,
      child: buildStatusBadge(ride.status),
    );
  }

// Helper methods for conditional rendering
  bool _shouldShowActionButtons(OfferedRideModel ride) {
    return widget.viewType == "toUser" && ride.status == "pending";
  }

  bool _shouldShowStatusBadge(OfferedRideModel ride) {
    return ride.status != "pending";
  }

  
  Future<void> _handleAcceptOffer(
      OfferedRideModel ride, OfferedRideController controller) async {
    // --- IMPORTANT: REMOVED LOADER HERE ---
    // ShowToastDialog.showLoader("Processing...".tr); // MOVED THIS LINE

    try {
      print('🚩 Step 1: Starting _handleAcceptOffer for ride: ${ride.id}');
      print('Ride Data: ${ride.toJson()}');

      // Step 1: Fetch latest booking data
      if (ride.rideId != null && ride.rideId!.isNotEmpty) {
        print('Fetching booking data for rideId: ${ride.rideId}');
        // You might want a small loader *only* for this fetch if it's long,
        // but generally, these single fetches are quick enough not to need one.
        await _fetchBookingData(ride.rideId.toString());

        if (bookingData == null) {
          print('❌ Failed to load booking data after fetching.');
          ShowToastDialog.showToast("Failed to load booking data".tr);
          return;
        } else {
          print('✅ Booking data fetched: ${bookingData!.toJson()}');
        }
      } else {
        print('❌ Invalid ride information: rideId is null or empty.');
        ShowToastDialog.showToast("Invalid ride information".tr);
        return;
      }

      // Step 2: Calculate available seats
      int totalSeat = int.tryParse(bookingData!.totalSeat?.toString() ?? '0') ?? 0;
      int bookedSeat = int.tryParse(bookingData!.bookedSeat?.toString() ?? '0') ?? 0;
      int availableSeats = totalSeat - bookedSeat;

      print('Total seats: $totalSeat, Booked seats: $bookedSeat, Available seats: $availableSeats');

      if (availableSeats <= 0) {
        print('❌ No seats available for this ride.');
        ShowToastDialog.showToast("No seats available for this ride".tr);
        return;
      }

      // Step 3: Show passenger selection dialog
      print('Prompting user for passenger count selection...');
      final selectedPassengerCount = await _showPassengerSelectionDialog(availableSeats, ride);

      print('User selected passenger count: $selectedPassengerCount');

      if (selectedPassengerCount == null || selectedPassengerCount <= 0) {
        print('❌ User cancelled or selected invalid passenger count.');
        return; // User cancelled, just exit. No loader to close as it wasn't open.
      }

      // --- NEW: SHOW LOADER HERE, AFTER USER INTERACTION IS DONE ---
      ShowToastDialog.showLoader("Processing...".tr);

      // Step 4: Navigate to payment method selection
      double ridePrice = double.tryParse(ride.price?.toString() ?? "0") ?? 0;
      double totalAmount = ridePrice * selectedPassengerCount;
      print('Calculated total amount: $totalAmount');

      final paymentResult = await Get.to(const SelectPaymentMethodScreen(), arguments: {
        "type": "bookingSelect",
        "amount": totalAmount.toString()
      });

      print('Payment screen result: $paymentResult');

      // Step 5: Check payment method selection
      if (paymentResult == null || paymentResult['paymentType'] == null) {
        print('❌ No payment method selected.');
        ShowToastDialog.closeLoader(); // Close loader on error
        ShowToastDialog.showToast("Please select payment method".tr);
        return;
      }

      // Step 6: Set payment type in booking controller
      bookcontroller.paymentType.value = paymentResult['paymentType'];
      print('Payment type set in booking controller: ${bookcontroller.paymentType.value}');

      // Step 7: Fetch current user profile
      print('Fetching current user profile...');
      final currentUser = await FireStoreUtils.getCurrentUserProfile();

      if (currentUser == null) {
        print('❌ Failed to load user profile.');
        ShowToastDialog.closeLoader(); // Close loader on error
        ShowToastDialog.showToast("Failed to load user profile".tr);
        return;
      }
      print('✅ User profile loaded: ${currentUser.toJson()}');

      // Step 8: Validate passenger count with available seats
      int requestedSeats = selectedPassengerCount;
      if (availableSeats < requestedSeats) {
        print('❌ Not enough seats available. Requested: $requestedSeats, Available: $availableSeats');
        ShowToastDialog.closeLoader(); // Close loader on error
        ShowToastDialog.showToast(
            "Not enough seats available. Only $availableSeats seats left".tr);
        return;
      }

      print('✅ Seats validation passed.');

      // Step 9: Double-check payment method
      if (bookcontroller.paymentType.value.isEmpty) {
        print('❌ Payment type in controller is empty.');
        ShowToastDialog.closeLoader(); // Close loader on error
        ShowToastDialog.showToast("Please select payment method".tr);
        return;
      }

      // Step 10: Set up booking controller
      print('Setting up booking controller...');
      await _setupBookingController(ride, bookingData!);
      print('✅ Booking controller setup completed.');

      // Step 11: Check gender restrictions
      bool isWoman = currentUser.gender == "Ms./Mrs.";
      bool isWomenOnlyRide = bookingData!.womenOnly == true;
      print('Gender check: isWoman=$isWoman, isWomenOnlyRide=$isWomenOnlyRide');

      if (isWomenOnlyRide && !isWoman) {
        print('❌ This ride is for women only, user is not eligible.');
        ShowToastDialog.closeLoader(); // Close loader on error
        ShowToastDialog.showToast("This ride is for women only".tr);
        return;
      }

      // Step 12: Set the number of seats being booked
      bookcontroller.homeController.numberOfSheet.value = requestedSeats;
      print('Set requested seats in booking controller: $requestedSeats');

      // --- NEW: Update the BookingModel's price ---
      if (bookingData!.pricePerSeat != ride.price?.toString()) {
        print('Updating BookingModel price from ${bookingData!.pricePerSeat} to ${ride.price}...');
        bookingData!.pricePerSeat = ride.price?.toString();
      }

      // Step 13: Proceed with booking (which will now use the updated bookingData price)
      print('Proceeding to place booking...');
      await bookcontroller.bookingPlace();
      print('✅ Booking placed successfully.');

      // Step 14: Update offered ride status to accepted
      print('Updating offered ride status to "accepted"...');
      await controller.updateRideStatus(ride.id!, "accepted");
      print('✅ Offered ride status updated to "accepted".');

      ShowToastDialog.closeLoader(); // Close loader on success
      ShowToastDialog.showToast("Ride offer accepted successfully!".tr);
    } catch (e, stackTrace) {
      print('❌ Error during booking process: $e');
      print('📜 Stacktrace: $stackTrace');
      ShowToastDialog.closeLoader(); // Always ensure loader is closed on error
      ShowToastDialog.showToast("An error occurred. Please try again".tr);
    }
  }
// Add this new method to show passenger selection dialog
  Future<int?> _showPassengerSelectionDialog(
      int availableSeats, OfferedRideModel ride) async {
    int selectedCount = 1; // Default to 1 passenger

    return await Get.dialog<int>(
      AlertDialog(
        title: Text(
          "Select Passengers",
          style: TextStyle(
            fontFamily: AppThemeData.semiBold,
            fontSize: 18,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Available seats: $availableSeats",
              style: TextStyle(
                fontFamily: AppThemeData.regular,
                fontSize: 14,
                color: AppThemeData.grey600,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              "How many passengers?",
              style: TextStyle(
                fontFamily: AppThemeData.medium,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 16),
            StatefulBuilder(
              builder: (context, setState) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: selectedCount > 1
                          ? () {
                              setState(() {
                                selectedCount--;
                              });
                            }
                          : null,
                      icon: Icon(
                        Icons.remove_circle_outline,
                        color: selectedCount > 1
                            ? AppThemeData.primary300
                            : AppThemeData.grey400,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 8),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppThemeData.primary300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        selectedCount.toString(),
                        style: TextStyle(
                          fontFamily: AppThemeData.semiBold,
                          fontSize: 18,
                          color: AppThemeData.primary300,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: selectedCount < availableSeats
                          ? () {
                              setState(() {
                                selectedCount++;
                              });
                            }
                          : null,
                      icon: Icon(
                        Icons.add_circle_outline,
                        color: selectedCount < availableSeats
                            ? AppThemeData.primary300
                            : AppThemeData.grey400,
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            Text(
              "Price per passenger: \$${ride.price ?? 'N/A'}",
              style: TextStyle(
                fontFamily: AppThemeData.regular,
                fontSize: 12,
                color: AppThemeData.grey600,
              ),
            ),
            const SizedBox(height: 4),
            StatefulBuilder(
              builder: (context, setState) {
                final totalPrice =
                    (double.tryParse(ride.price?.toString() ?? "0") ?? 0) *
                        selectedCount;
                return Text(
                  "Total: \$${totalPrice.toStringAsFixed(2)}",
                  style: TextStyle(
                    fontFamily: AppThemeData.semiBold,
                    fontSize: 16,
                    color: AppThemeData.primary300,
                  ),
                );
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: null),
            child: Text(
              "Cancel",
              style: TextStyle(
                color: AppThemeData.grey600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: selectedCount),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppThemeData.primary300,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text("Continue"),
          ),
        ],
      ),
      barrierDismissible: false,
    );
  }

// Add this helper method to set up the booking controller properly:
  Future<void> _setupBookingController(
      OfferedRideModel ride, BookingModel bookingData) async {
    try {
      // Set the booking model in the controller
      bookcontroller.bookingModel.value = bookingData;

      // Create stop over model from the offered ride data
      StopOverModel stopOverModel = (bookingData.stopOverList != null &&
              bookingData.stopOverList!.isNotEmpty)
          ? bookingData.stopOverList!.first
          : StopOverModel();
      stopOverModel.price = ride.price?.toString() ?? "0";
      stopOverModel.startAddress = ride.pickUpAddress ?? "";
      stopOverModel.endAddress = ride.dropAddress ?? "";

      bookcontroller.stopOverModel.value = stopOverModel;
      if (ride.pickupLocation != null) {
        bookcontroller.homeController.pickUpLocation.value = Location(
          lat: ride.pickupLocation!.geometry?.location?.lat,
          lng: ride.pickupLocation!.geometry?.location?.lng,
        );
      }

      if (ride.dropLocation != null) {
        bookcontroller.homeController.dropLocation.value = Location(
          lat: ride.dropLocation!.geometry?.location?.lat,
          lng: ride.dropLocation!.geometry?.location?.lng,
        );
      }

      // Get publisher user details
      if (ride.driverId != null && ride.driverId!.isNotEmpty) {
        final publisherUser =
            await FireStoreUtils.getUserProfile(ride.driverId!);
        if (publisherUser != null) {
          bookcontroller.publisherUserModel.value = publisherUser;
        }
      }

      print('Booking controller setup completed');
    } catch (e) {
      print('Error setting up booking controller: $e');
      throw e;
    }
  }
}
