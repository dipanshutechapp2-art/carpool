import 'dart:async';
import 'dart:math' show cos, sqrt, asin;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:location/location.dart';
import 'package:poolmate/constant/constant.dart';
import 'package:poolmate/controller/booking_deatils_controller.dart';
import 'package:poolmate/model/booking_model.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:poolmate/utils/dark_theme_provider.dart';
import 'package:poolmate/utils/fire_store_utils.dart';
import 'package:provider/provider.dart';

class DriverTrackingScreen extends StatefulWidget {
  dynamic bookingId;
  DriverTrackingScreen({super.key,this.bookingId});

  @override
  State<DriverTrackingScreen> createState() => _DriverTrackingScreenState();
}

class _DriverTrackingScreenState extends State<DriverTrackingScreen> {
  // Option 1: Try to find existing controller, if not found, use arguments
  late BookingDetailsController bookingDetailsController;
  late BookingModel bookingModel;
  
  GoogleMapController? mapController;
  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  BitmapDescriptor? driverIcon;
  BitmapDescriptor? userIcon;
  StreamSubscription? bookingSubscription;
  bool _mapInitialized = false;
  
  // Location tracking
  Location _locationService = Location();
  LocationData? _currentLocation;
  StreamSubscription<LocationData>? _locationSubscription;
  
  // Distance calculation
  double _distanceInKm = 0.0;
  String _formattedDistance = "Calculating...";
  String _estimatedArrival = "Calculating...";
  
  // For camera animation
  CameraPosition _initialPosition = const CameraPosition(
    target: LatLng(37.42796133580664, -122.085749655962),
    zoom: 14.0,
  );
  
  // Flag to track if driver location data has been processed
  bool _isProcessingDriverLocation = false;
  
  @override
  void initState() {
    super.initState();
    
    // Initialize controller and booking model
    _initializeBookingData();
    
    // Set custom marker for driver
    _loadMarkerIcons();
    
    // Start listening to booking updates - do this first
    _listenToBookingUpdates();
    
    // Initialize user location tracking
    _initLocationService();
  }

  void _initializeBookingData() {
    try {
      // Option 1: Try to find existing controller first
      if (Get.isRegistered<BookingDetailsController>(tag: widget.bookingId ?? '')) {
        bookingDetailsController = Get.find<BookingDetailsController>(tag: widget.bookingId ?? '');
        print("Found existing BookingDetailsController");
        
        // Check if the controller has valid data
        if (bookingDetailsController.bookingModel.value.id != null && 
            bookingDetailsController.bookingModel.value.id!.isNotEmpty) {
          bookingModel = bookingDetailsController.bookingModel.value;
          print("Using existing booking data: ${bookingModel.id}");
        } else {
          // Controller exists but no data, try to get from arguments
          _getBookingFromArguments();
        }
      } else {
        // Controller not found, try arguments first, then create new controller
        _getBookingFromArguments();
      }
    } catch (e) {
      print("Error initializing booking data: $e");
      _getBookingFromArguments();
    }

    // Initialize map with first stopover location if available
    if (bookingModel.stopOver != null && 
        bookingModel.stopOver!.isNotEmpty && 
        bookingModel.stopOver!.first.geometry != null &&
        bookingModel.stopOver!.first.geometry!.location != null) {
      
      final firstLocation = bookingModel.stopOver!.first.geometry!.location!;
      _initialPosition = CameraPosition(
        target: LatLng(
          firstLocation.lat ?? 37.42796133580664,
          firstLocation.lng ?? -122.085749655962
        ),
        zoom: 14.0,
      );
    }
  }

  void _getBookingFromArguments() {
    try {
      // Try to get booking model from arguments
      if (Get.arguments != null && Get.arguments is Map) {
        final args = Get.arguments as Map;
        if (args.containsKey('bookingModel')) {
          bookingModel = args['bookingModel'] as BookingModel;
          print("Got booking model from arguments: ${bookingModel.id}");
          
          // Create or update controller with this data
          if (Get.isRegistered<BookingDetailsController>(tag: widget.bookingId ?? '')) {
            bookingDetailsController = Get.find<BookingDetailsController>(tag: widget.bookingId ?? '');
            bookingDetailsController.bookingModel.value = bookingModel;
          } else {
            // Create new controller and register it
            bookingDetailsController = BookingDetailsController();
            bookingDetailsController.bookingModel.value = bookingModel;
            Get.put(bookingDetailsController, tag: widget.bookingId ?? '');
          }
          return;
        }
      }
      
      // If no arguments, try to find controller and check if it has data
      if (Get.isRegistered<BookingDetailsController>(tag: widget.bookingId ?? '')) {
        bookingDetailsController = Get.find<BookingDetailsController>(tag: widget.bookingId ?? '');
        if (bookingDetailsController.bookingModel.value.id != null) {
          bookingModel = bookingDetailsController.bookingModel.value;
          print("Using controller data as fallback: ${bookingModel.id}");
          return;
        }
      }
      
      // Last resort: create new controller with empty model
      print("No booking data found, creating empty controller");
      bookingDetailsController = Get.put(BookingDetailsController(), tag: widget.bookingId ?? '');
      bookingModel = bookingDetailsController.bookingModel.value;
      
    } catch (e) {
      print("Error getting booking from arguments: $e");
      // Create fallback controller
      bookingDetailsController = Get.put(BookingDetailsController(), tag: widget.bookingId ?? '');
      bookingModel = bookingDetailsController.bookingModel.value;
    }
  }

  // Load all marker icons
  Future<void> _loadMarkerIcons() async {
    try {
      // Load driver icon
      final driverIconFuture = BitmapDescriptor.fromAssetImage(
        const ImageConfiguration(size: Size(48, 48)),
        'assets/icons/car_marker.png',
      );
      
      // Load user icon
      final userIconFuture = BitmapDescriptor.fromAssetImage(
        const ImageConfiguration(size: Size(48, 48)),
        'assets/icons/user_marker.png',
      );
      
      // Wait for both icons to load
      final icons = await Future.wait([driverIconFuture, userIconFuture]);
      
      // Set icons if the widget is still mounted
      if (mounted) {
        setState(() {
          driverIcon = icons[0];
          userIcon = icons[1];
          
          // Refresh markers if map is already initialized
          if (_mapInitialized) {
            _updateAllMarkers();
          }
        });
      }
    } catch (e) {
      print("Error loading marker icons: $e");
    }
  }
  
  // Initialize location service
  Future<void> _initLocationService() async {
    bool serviceEnabled;
    PermissionStatus permissionGranted;

    // Check if location service is enabled
    serviceEnabled = await _locationService.serviceEnabled();
    if (!serviceEnabled) {
      serviceEnabled = await _locationService.requestService();
      if (!serviceEnabled) {
        print("Location service not enabled");
        return;
      }
    }

    // Check location permission
    permissionGranted = await _locationService.hasPermission();
    if (permissionGranted == PermissionStatus.denied) {
      permissionGranted = await _locationService.requestPermission();
      if (permissionGranted != PermissionStatus.granted) {
        print("Location permission not granted");
        return;
      }
    }

    // Get initial location
    try {
      _currentLocation = await _locationService.getLocation();
      print("Initial user location: $_currentLocation");
      
      // Update user marker if the widget is still mounted
      if (mounted) {
        _updateUserMarker();
        _updateRouteAndDistance();
      }
      
      // Start location updates subscription
      _locationSubscription = _locationService.onLocationChanged.listen((LocationData locationData) {
        if (mounted) {
          setState(() {
            _currentLocation = locationData;
            _updateUserMarker();
            _updateRouteAndDistance();
          });
        }
      });
    } catch (e) {
      print("Error getting location: $e");
    }
  }
  
  void _listenToBookingUpdates() {
    // Make sure any previous subscription is cancelled
    bookingSubscription?.cancel();
    
    // Check if we have a valid booking ID
    if (bookingModel.id == null || bookingModel.id!.isEmpty) {
      print("No valid booking ID found for listening to updates");
      return;
    }
    
    // Set up the Firebase listener with improved error handling
    bookingSubscription = FireStoreUtils.fireStore
      .collection('bookings')
      .doc(bookingModel.id!)
      .snapshots()
      .listen((snapshot) {
        if (!snapshot.exists) {
          print("No booking document found with ID: ${bookingModel.id}");
          return;
        }
        
        try {
          // Get a clean copy of the updated booking
          final updatedBooking = BookingModel.fromJson(snapshot.data()!);
          
          print("Booking update received: ${updatedBooking.id}");
          if (updatedBooking.driverLocation != null) {
            print("Updated driver location: ${updatedBooking.driverLocation}");
            print("isDriverLocationSharing: ${updatedBooking.isDriverLocationSharing}");
            
            // Use a flag to prevent reentrant updates if we're already processing
            if (!_isProcessingDriverLocation) {
              _isProcessingDriverLocation = true;
              
              // Update driver location in both the local model and controller
              if (mounted) {
                setState(() {
                  bookingModel = updatedBooking;
                  bookingDetailsController.bookingModel.value = updatedBooking;
                });
                
                // Update the driver marker with the new location data
                _updateDriverMarker();
                
                // Update route based on new driver position
                _updateRouteAndDistance();
                
                // Reset the processing flag after a brief delay
                Future.delayed(const Duration(milliseconds: 100), () {
                  _isProcessingDriverLocation = false;
                });
              }
            }
          } else {
            // Still update the model even if driver location is null
            if (mounted) {
              setState(() {
                bookingModel = updatedBooking;
                bookingDetailsController.bookingModel.value = updatedBooking;
              });
            }
          }
        } catch (e) {
          print("Error processing booking update: $e");
          _isProcessingDriverLocation = false;
        }
      }, onError: (error) {
        print("Error in booking listener: $error");
        _isProcessingDriverLocation = false;
        
        // Try to reconnect after a delay if there's an error
        Future.delayed(const Duration(seconds: 5), () {
          if (mounted) {
            _listenToBookingUpdates();
          }
        });
      });
  }

  // Update all markers
  void _updateAllMarkers() {
    // Clear existing markers
    _markers.clear();
    
    // Add fixed markers (origin, destination)
    _updateRouteMarkers();
    
    // Add user marker
    _updateUserMarker();
    
    // Add driver marker
    _updateDriverMarker();
    
    if (mounted) {
      setState(() {});
    }
  }

  void _updateUserMarker() {
    if (_currentLocation == null) {
      print("Cannot update user marker: current location is null");
      return;
    }
    
    // Remove existing user marker if any
    _markers.removeWhere((m) => m.markerId.value == 'user');
    
    // Add new user marker
    _markers.add(
      Marker(
        markerId: const MarkerId('user'),
        position: LatLng(_currentLocation!.latitude!, _currentLocation!.longitude!),
        icon: userIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        infoWindow: const InfoWindow(
          title: "Your Location",
        ),
      ),
    );
  }
  
  void _updateDriverMarker() {
    // Debug the driver location data
    print('Booking Model: ${bookingModel.toJson()}');
    print("Updating driver marker with location data: ${bookingModel.driverLocation}");
    print("isDriverLocationSharing: ${bookingModel.isDriverLocationSharing}");
  
    // Remove existing driver marker if any
    _markers.removeWhere((m) => m.markerId.value == 'driver');
  
    // Then add or update the driver marker if location is available
    if (bookingModel.isDriverLocationSharing == true && bookingModel.driverLocation != null) {
      try {
        // Extract location data - with additional safety checks
        dynamic latValue = bookingModel.driverLocation!['latitude'];
        dynamic lngValue = bookingModel.driverLocation!['longitude'];
        dynamic headingValue = bookingModel.driverLocation!['heading'];
        
        // Convert values to double with strong type checking
        double? lat = _getDoubleValue(latValue);
        double? lng = _getDoubleValue(lngValue);
        double heading = _getDoubleValue(headingValue) ?? 0.0;
        
        print("Extracted lat: $lat, lng: $lng, heading: $heading");
        
        // Only proceed if we have valid coordinates
        if (lat != null && lng != null && lat != 0 && lng != 0) {
          // Create or update marker
          final LatLng driverPosition = LatLng(lat, lng);
          
          // Add new driver marker
          _markers.add(
            Marker(
              markerId: const MarkerId('driver'),
              position: driverPosition,
              rotation: heading,
              icon: driverIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
              infoWindow: InfoWindow(
                title: "Driver",
                snippet: "On the way to ${_getNextDestination()}",
              ),
            ),
          );
          
          print("Driver marker updated at position: $driverPosition");
          
          // Force redraw of map
          if (mounted) {
            setState(() {});
          }
        } else {
          print("Invalid coordinates: lat=$lat, lng=$lng");
        }
      } catch (e) {
        print("Error updating driver marker: $e");
      }
    } else {
      print("Driver location not available or sharing disabled");
    }
  }
  
  void _updateRouteAndDistance() {
    // Exit if map not initialized
    if (!_mapInitialized) {
      print("Map not initialized yet, skipping route update");
      return;
    }
    
    // Make sure we have both driver and user locations
    if (bookingModel.driverLocation == null || _currentLocation == null) {
      print("Cannot update route: missing location data");
      return;
    }
    
    try {
      // Extract driver location
      double? driverLat = _getDoubleValue(bookingModel.driverLocation!['latitude']);
      double? driverLng = _getDoubleValue(bookingModel.driverLocation!['longitude']);
      
      // Extract user location
      double? userLat = _currentLocation!.latitude;
      double? userLng = _currentLocation!.longitude;
      
      // Verify coordinates
      if (driverLat == null || driverLng == null || userLat == null || userLng == null) {
        print("Invalid coordinates for route calculation");
        return;
      }
      
      // Calculate distance
      _distanceInKm = _calculateDistance(
        userLat, userLng,
        driverLat, driverLng
      );
      
      // Format distance
      _formattedDistance = _formatDistance(_distanceInKm);
      
      // Calculate estimated arrival time (simple estimate)
      _estimatedArrival = _calculateEstimatedArrival(_distanceInKm);
      
      // Update polyline
      _updateRouteLine(
        LatLng(userLat, userLng),
        LatLng(driverLat, driverLng)
      );
      
      // Adjust camera to show both points
      _adjustCameraToShowBothPoints(
        LatLng(userLat, userLng),
        LatLng(driverLat, driverLng)
      );
      
      print("Route updated, distance: $_distanceInKm mile, ETA: $_estimatedArrival");
      
      // Force UI update
      if (mounted) {
        setState(() {});
      }
      
    } catch (e) {
      print("Error updating route and distance: $e");
    }
  }
  
  void _updateRouteLine(LatLng userLocation, LatLng driverLocation) {
    // Clear existing polylines
    _polylines.clear();
    
    // Create a new polyline
    _polylines.add(
      Polyline(
        polylineId: const PolylineId('user_to_driver'),
        points: [userLocation, driverLocation],
        color: AppThemeData.primary300,
        width: 4,
      ),
    );
  }
  
  void _adjustCameraToShowBothPoints(LatLng point1, LatLng point2) {
    if (mapController == null) return;
    
    // Calculate bounds
    double minLat = point1.latitude  < point2.latitude ? point1.latitude : point2.latitude;
    double maxLat = point1.latitude  > point2.latitude ? point1.latitude : point2.latitude;
    double minLng = point1.longitude < point2.longitude ? point1.longitude : point2.longitude;
    double maxLng = point1.longitude > point2.longitude ? point1.longitude : point2.longitude;
    
    // Add padding
    double latPadding = (maxLat - minLat) * 0.25;
    double lngPadding = (maxLng - minLng) * 0.25;
    
    // Create bounds with padding
    LatLngBounds bounds = LatLngBounds(
      southwest: LatLng(minLat - latPadding, minLng - lngPadding),
      northeast: LatLng(maxLat + latPadding, maxLng + lngPadding),
    );
    
    // Animate camera to show both points
    try {
      CameraUpdate cameraUpdate = CameraUpdate.newLatLngBounds(bounds, 50);
      mapController!.animateCamera(cameraUpdate);
    } catch (e) {
      print("Error adjusting camera: $e");
    }
  }
  
  // Calculate distance between two points using Haversine formula
  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double p = 0.017453292519943295; // Math.PI / 180
    double a = 0.5 - cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) * cos(lat2 * p) * (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a)); // 2 * R; R = 6371 mile
  }
  
  // Format distance for display
  String _formatDistance(double distanceInKm) {
    if (distanceInKm < 1) {
      // Convert to meters
      int meters = (distanceInKm * 1000).round();
      return '$meters m';
    } else {
      // Keep in kilometers with one decimal place
      return '${distanceInKm.toStringAsFixed(1)} mile';
    }
  }
  
  // Calculate estimated arrival time (simple estimate)
  String _calculateEstimatedArrival(double distanceInKm) {
    // Assume average speed of 30 mile/h in city traffic
    const double averageSpeedKmh = 30.0;
    
    // Calculate time in minutes
    double timeInMinutes = (distanceInKm / averageSpeedKmh) * 60;
    
    if (timeInMinutes < 1) {
      return 'Less than a minute';
    } else if (timeInMinutes < 60) {
      int minutes = timeInMinutes.round();
      return '$minutes ${minutes == 1 ? 'minute' : 'minutes'}';
    } else {
      int hours = (timeInMinutes / 60).floor();
      int remainingMinutes = (timeInMinutes % 60).round();
      return '$hours ${hours == 1 ? 'hour' : 'hours'} $remainingMinutes ${remainingMinutes == 1 ? 'minute' : 'minutes'}';
    }
  }
  
  // Helper method to safely convert any value to double
  double? _getDoubleValue(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      try {
        return double.parse(value);
      } catch (e) {
        return null;
      }
    }
    return null;
  }
  
  void _updateRouteMarkers() {
    if (bookingModel.stopOver == null || bookingModel.stopOver!.isEmpty) return;
    
    // Add origin marker
    final origin = bookingModel.stopOver!.first;
    if (origin.geometry != null && origin.geometry!.location != null) {
      final originLoc = origin.geometry!.location!;
      if (originLoc.lat != null && originLoc.lng != null) {
        _markers.add(
          Marker(
            markerId: const MarkerId('origin'),
            position: LatLng(originLoc.lat!, originLoc.lng!),
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
            infoWindow: InfoWindow(
              title: "Pickup",
              snippet: origin.name ?? "Origin",
            ),
          ),
        );
      }
    }
    
    // Add destination marker
    final destination = bookingModel.stopOver!.last;
    if (destination.geometry != null && destination.geometry!.location != null) {
      final destLoc = destination.geometry!.location!;
      if (destLoc.lat != null && destLoc.lng != null) {
        _markers.add(
          Marker(
            markerId: const MarkerId('destination'),
            position: LatLng(destLoc.lat!, destLoc.lng!),
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
            infoWindow: InfoWindow(
              title: "Destination",
              snippet: destination.name ?? "Final Destination",
            ),
          ),
        );
      }
    }
  }
  
  String _getNextDestination() {
    // Find the next destination that hasn't been reached yet
    if (bookingModel.stopOver != null) {
      for (var city in bookingModel.stopOver!) {
        if (city.isArrived != true) {
          return city.name ?? "destination";
        }
      }
    }
    return "final destination";
  }

  // Force refresh the map with current state
  void _forceRefreshMap() {
    print("Force refreshing map");
    
    // Cancel and reestablish the booking subscription
    _listenToBookingUpdates();
    
    if (_mapInitialized && mapController != null) {
      // Refresh all markers
      _updateAllMarkers();
      
      // Update route and distance calculations
      _updateRouteAndDistance();
    }
    
    // Force a rebuild
    if (mounted) {
      setState(() {
        // This empty setState forces a rebuild
      });
    }
  }
  
  @override
  void dispose() {
    // Clean up the controller when the widget is disposed
    mapController?.dispose();
    bookingSubscription?.cancel();
    _locationSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    
    return Scaffold(
      appBar: AppBar(
        backgroundColor: themeChange.getThem() ? AppThemeData.grey900 : AppThemeData.grey50,
        centerTitle: false,
        titleSpacing: 0,
        leading: InkWell(
          onTap: () {
            Get.back();
          },
          child: Icon(
            Icons.chevron_left_outlined,
            color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
          ),
        ),
        title: Text(
          "Track Driver".tr,
          style: TextStyle(
            color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey800, 
            fontFamily: AppThemeData.semiBold, 
            fontSize: 16
          ),
        ),
        elevation: 0,
        actions: [
          // Refresh button
          IconButton(
            icon: Icon(
              Icons.refresh,
              color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
            ),
            onPressed: _forceRefreshMap,
          ),
          // Recenter button
          IconButton(
            icon: Icon(
              Icons.gps_fixed,
              color: themeChange.getThem() ? AppThemeData.grey50 : AppThemeData.grey900,
            ),
            onPressed: () {
              if (_currentLocation != null && mapController != null) {
                mapController!.animateCamera(
                  CameraUpdate.newLatLngZoom(
                    LatLng(_currentLocation!.latitude!, _currentLocation!.longitude!),
                    16,
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: _initialPosition,
                  markers: _markers,
                  polylines: _polylines,
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false, 
                  mapType: MapType.normal,
                  zoomControlsEnabled: true,
                  onMapCreated: (GoogleMapController controller) {
                    setState(() {
                      mapController = controller;
                      _mapInitialized = true;
                      
                      // Apply night mode style if dark theme is enabled
                      if (themeChange.getThem()) {
                        controller.setMapStyle(_mapStyle);
                      }
                    });
                    
                    // Debug info
                    print("Map created and initialized");
                    
                    // Initialize markers
                    _updateAllMarkers();
                    _updateRouteAndDistance();
                  },
                ),
                
                // Distance floating card
                if (_distanceInKm > 0)
                  Positioned(
                    top: 16,
                    left: 16,
                    right: 16,
                    child: Card(
                      elevation: 4,
                      color: themeChange.getThem() ? AppThemeData.grey800 : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.directions_car,
                                  color: AppThemeData.primary300,
                                  size: 24,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  "Distance to driver",
                                  style: TextStyle(
                                    color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700,
                                    fontFamily: AppThemeData.medium,
                                    fontSize: 14,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  _formattedDistance,
                                  style: TextStyle(
                                    color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey900,
                                    fontFamily: AppThemeData.semiBold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(
                                  Icons.access_time,
                                  color: AppThemeData.primary300,
                                  size: 24,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  "Estimated arrival",
                                  style: TextStyle(
                                    color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700,
                                    fontFamily: AppThemeData.medium,
                                    fontSize: 14,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  _estimatedArrival,
                                  style: TextStyle(
                                    color: themeChange.getThem() ? AppThemeData.grey100 : AppThemeData.grey900,
                                    fontFamily: AppThemeData.semiBold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Bottom info panel
          Container(
            padding: const EdgeInsets.all(16),
            color: themeChange.getThem() ? AppThemeData.grey800 : AppThemeData.grey100,
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.access_time,
                      color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "Estimated Time: ${bookingDetailsController.bookingModel.value.estimatedTime ?? 'Calculating...'}",
                        style: TextStyle(
                          color: themeChange.getThem() ? AppThemeData.grey200 : AppThemeData.grey700,
                          fontFamily: AppThemeData.medium,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: _calculateTripProgress(),
                  backgroundColor: AppThemeData.grey300,
                  valueColor: AlwaysStoppedAnimation<Color>(AppThemeData.primary300),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _getOrigin(),
                      style: TextStyle(
                        color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600,
                        fontFamily: AppThemeData.regular,
                      ),
                    ),
                    Text(
                      _getDestination(),
                      style: TextStyle(
                        color: themeChange.getThem() ? AppThemeData.grey300 : AppThemeData.grey600,
                        fontFamily: AppThemeData.regular,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  double _calculateTripProgress() {
    // Calculate progress based on completed stops
    if (bookingDetailsController.bookingModel.value.stopOver == null || bookingDetailsController.bookingModel.value.stopOver!.isEmpty) {
      return 0.0;
    }
    
    int totalStops = bookingDetailsController.bookingModel.value.stopOver!.length;
    int completedStops = 0;
    
    for (var stop in bookingDetailsController.bookingModel.value.stopOver!) {
      if (stop.isArrived == true) {
        completedStops++;
      }
    }
    
    return totalStops > 0 ? completedStops / totalStops : 0.0;
  }
  
  String _getOrigin() {
    if (bookingDetailsController.bookingModel.value.stopOver != null && 
        bookingDetailsController.bookingModel.value.stopOver!.isNotEmpty && 
        bookingDetailsController.bookingModel.value.stopOver!.first.geometry != null && 
        bookingDetailsController.bookingModel.value.stopOver!.first.geometry!.location != null) {
      
      return bookingDetailsController.bookingModel.value.stopOver!.first.name ?? "Origin";
    }
    return "Origin";
  }
  
  String _getDestination() {
    if (bookingDetailsController.bookingModel.value.stopOver != null && 
        bookingDetailsController.bookingModel.value.stopOver!.isNotEmpty && 
        bookingDetailsController.bookingModel.value.stopOver!.last.geometry != null && 
        bookingDetailsController.bookingModel.value.stopOver!.last.geometry!.location != null) {
      
      return bookingDetailsController.bookingModel.value.stopOver!.last.name ?? "Destination";
    }
    return "Destination";
  }

  // Night mode map style
 static const String _mapStyle = '''
  [
    {
      "elementType": "geometry",
      "stylers": [
        {
          "color": "#212121"
        }
      ]
    },
    {
      "elementType": "labels.icon",
      "stylers": [
        {
          "visibility": "off"
        }
      ]
    },
    {
      "elementType": "labels.text.fill",
      "stylers": [
        {
          "color": "#757575"
        }
      ]
    },
    {
      "elementType": "labels.text.stroke",
      "stylers": [
        {
          "color": "#212121"
        }
      ]
    },
    {
      "featureType": "administrative",
      "elementType": "geometry",
      "stylers": [
        {
          "color": "#757575"
        }
      ]
    },
    {
      "featureType": "administrative.country",
      "elementType": "labels.text.fill",
      "stylers": [
        {
          "color": "#9e9e9e"
        }
      ]
    },
    {
      "featureType": "administrative.land_parcel",
      "stylers": [
        {
          "visibility": "off"
        }
      ]
    },
    {
      "featureType": "administrative.locality",
      "elementType": "labels.text.fill",
      "stylers": [
        {
          "color": "#bdbdbd"
        }
      ]
    },
    {
      "featureType": "poi",
      "elementType": "labels.text.fill",
      "stylers": [
        {
          "color": "#757575"
        }
      ]
    },
    {
      "featureType": "poi.park",
      "elementType": "geometry",
      "stylers": [
        {
          "color": "#181818"
        }
      ]
    },
    {
      "featureType": "poi.park",
      "elementType": "labels.text.fill",
      "stylers": [
        {
          "color": "#616161"
        }
      ]
    },
    {
      "featureType": "poi.park",
      "elementType": "labels.text.stroke",
      "stylers": [
        {
          "color": "#1b1b1b"
        }
      ]
    },
    {
      "featureType": "road",
      "elementType": "geometry.fill",
      "stylers": [
        {
          "color": "#2c2c2c"
        }
      ]
    },
    {
      "featureType": "road",
      "elementType": "labels.text.fill",
      "stylers": [
        {
          "color": "#8a8a8a"
        }
      ]
    },
    {
      "featureType": "road.arterial",
      "elementType": "geometry",
      "stylers": [
        {
          "color": "#373737"
        }
      ]
    },
    {
      "featureType": "road.highway",
      "elementType": "geometry",
      "stylers": [
        {
          "color": "#3c3c3c"
        }
      ]
    },
    {
      "featureType": "road.highway.controlled_access",
      "elementType": "geometry",
      "stylers": [
        {
          "color": "#4e4e4e"
        }
      ]
    },
    {
      "featureType": "road.local",
      "elementType": "labels.text.fill",
      "stylers": [
        {
          "color": "#616161"
        }
      ]
    },
    {
      "featureType": "transit",
      "elementType": "labels.text.fill",
      "stylers": [
        {
          "color": "#757575"
        }
      ]
    },
    {
      "featureType": "water",
      "elementType": "geometry",
      "stylers": [
        {
          "color": "#000000"
        }
      ]
    },
    {
      "featureType": "water",
      "elementType": "labels.text.fill",
      "stylers": [
        {
          "color": "#3d3d3d"
        }
      ]
    }
  ]
  ''';}