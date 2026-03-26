// recurring_ride_selector.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// Replace with your actual theme import
import 'package:poolmate/themes/app_them_data.dart';

class RecurringRideSelector extends StatefulWidget {
  final Function(bool, Map<String, String>, DateTime?, DateTime?, int?) onSelection;
  final bool? isRecurring;
  final Map<String, String>? recurringDays; // Changed to Map<String, String>
  final DateTime? startDate; // Not actively used in this version but kept for future
  final DateTime? endDate;   // Not actively used in this version but kept for future
  final int? frequency;      // Not actively used in this version but kept for future
  final DateTime? initialDateTime; // For pre-populating a single day/time

  const RecurringRideSelector({
    Key? key,
    required this.onSelection,
    this.isRecurring,
    this.recurringDays, // Changed type
    this.startDate,
    this.endDate,
    this.frequency,
    this.initialDateTime,
  }) : super(key: key);

  @override
  State<RecurringRideSelector> createState() => _RecurringRideSelectorState();
}

class _RecurringRideSelectorState extends State<RecurringRideSelector> {
  bool _isRecurring = false;
  Map<String, bool> _daySelection = {};
  Map<String, TimeOfDay> _dayTimes = {};
  TimeOfDay? _lastSelectedTime; // Stores the last time picked for convenience
  DateTime? _startDate;
  DateTime? _endDate;
  int _frequency = 1;

  final List<String> _weekDays = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday'
  ];

  // Helper to parse TimeOfDay from string (e.g., "TimeOfDay(17:19)")
  TimeOfDay _parseTimeOfDayString(String timeString) {
    final regex = RegExp(r'TimeOfDay\((\d{1,2}):(\d{2})\)');
    final match = regex.firstMatch(timeString);
    if (match != null && match.groupCount == 2) {
      final hour = int.parse(match.group(1)!);
      final minute = int.parse(match.group(2)!);
      return TimeOfDay(hour: hour, minute: minute);
    }
    return const TimeOfDay(hour: 9, minute: 0); // Default if parsing fails
  }

  @override
  void initState() {
    super.initState();
    _isRecurring = widget.isRecurring ?? false;
    _startDate = widget.startDate;
    _endDate = widget.endDate;
    _frequency = widget.frequency ?? 1;

    for (String day in _weekDays) {
      // Initialize day selection based on widget.recurringDays keys
      _daySelection[day] = widget.recurringDays?.containsKey(day) ?? false;

      // Initialize day time based on widget.recurringDays or initialDateTime or a default
      if (_daySelection[day]! && widget.recurringDays!.containsKey(day)) {
        _dayTimes[day] = _parseTimeOfDayString(widget.recurringDays![day]!);
        _lastSelectedTime = _dayTimes[day]; // Set last selected time for pre-filled day
      } else if (_daySelection[day]! && widget.initialDateTime != null && DateFormat('EEEE').format(widget.initialDateTime!) == day) {
        _dayTimes[day] = TimeOfDay.fromDateTime(widget.initialDateTime!);
        _lastSelectedTime = _dayTimes[day]; // Set last selected time for pre-filled day
      } else {
        _dayTimes[day] = const TimeOfDay(hour: 9, minute: 0); // Default time
      }
    }

    _initializeSelectionBasedOnInitialDateTime();

    // Call saveState immediately after initialization to reflect defaults
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _saveState();
    });
  }

  void _initializeSelectionBasedOnInitialDateTime() {
    // This function ensures that if recurring is enabled and there's an initialDateTime,
    // that day/time is pre-selected.
    // It also sets a default day if recurring is enabled but no initial setup exists.

    // If recurring is enabled AND we have an initialDateTime AND no existing recurring days were passed (fresh setup)
    if (_isRecurring && widget.initialDateTime != null && (widget.recurringDays == null || widget.recurringDays!.isEmpty || !widget.recurringDays!.containsKey(DateFormat('EEEE').format(widget.initialDateTime!)))) {
      final dayName = DateFormat('EEEE').format(widget.initialDateTime!);
      final timeOfDay = TimeOfDay.fromDateTime(widget.initialDateTime!);

      // Only set if not already explicitly selected via widget.recurringDays
      if (!(_daySelection[dayName] ?? false)) {
        setState(() {
          _daySelection[dayName] = true;
          _dayTimes[dayName] = timeOfDay;
          _lastSelectedTime = timeOfDay;
        });
      }
    } else if (_isRecurring && (widget.initialDateTime == null || widget.recurringDays == null || widget.recurringDays!.isEmpty || _daySelection.values.every((selected) => !selected))) {
      // If recurring is enabled but no initial date/time or existing recurring days,
      // select the next day by default, but only if no day is currently selected.
      bool anyDaySelected = _daySelection.values.any((selected) => selected);
      if (!anyDaySelected) {
        // Get today's weekday index (1=Monday, 7=Sunday)
        // Calculate tomorrow's index, wrapping around to Sunday (0) if today was Saturday (6)
        int nextDayIndex = (DateTime.now().weekday % 7); // 0=Sunday, 6=Saturday
        // We want the *next* day, so if it's currently Sunday (0), next day is Monday (1)
        // If it's Saturday (6), next day is Sunday (0)
        nextDayIndex = (nextDayIndex + 1) % 7;

        final nextDayName = _weekDays[nextDayIndex];

        setState(() {
          _daySelection[nextDayName] = true;
          _dayTimes[nextDayName] = const TimeOfDay(hour: 9, minute: 0); // Default time for the next day
          _lastSelectedTime = _dayTimes[nextDayName];
        });
      }
    }
  }


  // Orders weekdays starting from today for better user experience
  List<String> _orderedWeekDays() {
    int todayIndex = DateTime.now().weekday % 7; // 0 = Sunday, 1 = Monday, ..., 6 = Saturday
    List<String> orderedList = [];
    for (int i = 0; i < 7; i++) {
      orderedList.add(_weekDays[(todayIndex + i) % 7]);
    }
    return orderedList;
  }

  void _showRecurringOptionsBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24), // Increased border radius
                  topRight: Radius.circular(24),
                ),
                boxShadow: [ // Added subtle shadow
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 10,
                    offset: Offset(0, -5),
                  ),
                ],
              ),
              child: DraggableScrollableSheet(
                initialChildSize: 0.6,
                minChildSize: 0.3,
                maxChildSize: 0.9,
                expand: false,
                builder: (context, scrollController) {
                  return Column(
                    children: [
                      // Handle bar
                      Container(
                        margin: const EdgeInsets.symmetric(vertical: 12), // Adjusted margin
                        height: 5, // Slightly thicker handle
                        width: 50, // Slightly wider handle
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2.5),
                        ),
                      ),
                      // Title
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8), // Adjusted padding
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Set Recurring Schedule',
                              style: TextStyle(
                                fontSize: 22, // Slightly larger font size
                                fontWeight: FontWeight.bold,
                                color: Colors.black87, // Darker color for title
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.close, color: Colors.grey[600]), // Close icon
                              onPressed: () => Navigator.pop(context),
                            ),
                          ],
                        ),
                      ),
                      Divider(height: 1, color: Colors.grey[200]), // Subtle divider
                      // Content
                      Expanded(
                        child: SingleChildScrollView(
                          controller: scrollController,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10), // Adjusted padding
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Select Days and Time:',
                                style: TextStyle(
                                  fontSize: 17, // Adjusted font size
                                  fontWeight: FontWeight.w600, // Slightly less bold
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 15), // Increased spacing
                              Column(
                                children: _orderedWeekDays().map((day) {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 6), // Increased vertical padding
                                    child: AnimatedContainer( // Added AnimatedContainer for smooth transitions
                                      duration: const Duration(milliseconds: 200),
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), // Increased padding
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                          color: _daySelection[day]!
                                              ? AppThemeData.primary300 // Primary color for selected
                                              : Colors.grey.shade300,
                                          width: _daySelection[day]! ? 2 : 1,
                                        ),
                                        borderRadius: BorderRadius.circular(12), // More rounded corners
                                        color: _daySelection[day]!
                                            ? AppThemeData.primary300.withOpacity(0.08) // Lighter primary tint
                                            : Colors.white,
                                        boxShadow: _daySelection[day]!
                                            ? [BoxShadow(
                                                color: AppThemeData.primary300.withOpacity(0.1),
                                                blurRadius: 4,
                                                offset: Offset(0, 2),
                                              )]
                                            : [],
                                      ),
                                      child: Row(
                                        children: [
                                          SizedBox(
                                            width: 24, // Fixed width for checkbox to align text
                                            height: 24,
                                            child: Checkbox(
                                              value: _daySelection[day],
                                              activeColor: AppThemeData.primary300,
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(4), // Slightly rounded checkbox
                                              ),
                                              onChanged: (selected) {
                                                setModalState(() {
                                                  _daySelection[day] = selected ?? false;
                                                  if (_daySelection[day]!) {
                                                    _dayTimes[day] = _lastSelectedTime ?? const TimeOfDay(hour: 9, minute: 0);
                                                  } else {
                                                    _dayTimes.remove(day);
                                                  }
                                                });
                                                setState(() {}); // Update parent state
                                                _saveState();
                                              },
                                            ),
                                          ),
                                          const SizedBox(width: 12), // Spacing between checkbox and text
                                          Expanded(
                                            child: Text(
                                              day,
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: _daySelection[day]!
                                                    ? FontWeight.w700 // Bolder when selected
                                                    : FontWeight.w500,
                                                color: _daySelection[day]!
                                                    ? AppThemeData.primary300 // Primary color for selected text
                                                    : Colors.black87,
                                              ),
                                            ),
                                          ),
                                          GestureDetector( // Make time display tappable
                                            onTap: _daySelection[day]!
                                                ? () async {
                                                    final TimeOfDay? pickedTime = await showTimePicker(
                                                      context: context,
                                                      initialTime: _dayTimes[day] ?? TimeOfDay.now(),
                                                      builder: (BuildContext context, Widget? child) {
                                                        return Theme( // Apply theme to time picker
                                                          data: ThemeData.light().copyWith(
                                                            colorScheme: ColorScheme.light(
                                                              primary: AppThemeData.primary300, // Header background color
                                                              onPrimary: Colors.white, // Header text color
                                                              onSurface: Colors.black87, // Body text color
                                                            ),
                                                            textButtonTheme: TextButtonThemeData(
                                                              style: TextButton.styleFrom(
                                                                foregroundColor: AppThemeData.primary300, // Button text color
                                                              ),
                                                            ),
                                                          ),
                                                          child: child!,
                                                        );
                                                      }
                                                    );
                                                    if (pickedTime != null) {
                                                      setModalState(() {
                                                        _dayTimes[day] = pickedTime;
                                                        _lastSelectedTime = pickedTime;
                                                      });
                                                      setState(() {});
                                                      _saveState();
                                                    }
                                                  }
                                                : null,
                                          child: AnimatedContainer( // Animated for time display as well
                                            duration: const Duration(milliseconds: 200),
                                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), // Adjusted padding
                                            decoration: BoxDecoration(
                                              color: _daySelection[day]!
                                                  ? AppThemeData.primary300 // Primary background for selected time
                                                  : Colors.grey.shade100, // Light grey for unselected
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              _daySelection[day]!
                                                  ? _dayTimes[day]!.format(context)
                                                  : 'Not Set', // More descriptive text
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: _daySelection[day]!
                                                    ? Colors.white
                                                    : Colors.grey.shade600,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Icon(
                                          Icons.edit, // Edit icon instead of access_time for clarity
                                          size: 20,
                                          color: _daySelection[day]!
                                              ? AppThemeData.primary300
                                              : Colors.grey.shade400,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 30), // Increased spacing before buttons
                          ],
                          ))),
                      // Action buttons
                  Padding(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20), // Adjusted padding
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton( // Used OutlinedButton for 'Cancel'
                                onPressed: () {
                                  Navigator.pop(context);
                                },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppThemeData.primary300,
                                  side: BorderSide(color: AppThemeData.primary300), // Primary color border
                                  padding: const EdgeInsets.symmetric(vertical: 14), // Larger padding
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10), // More rounded
                                  ),
                                ),
                                child: const Text(
                                  'Cancel',
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () {
                                  _saveState();
                                  Navigator.pop(context);
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppThemeData.primary300,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 14), // Larger padding
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10), // More rounded
                                  ),
                                  elevation: 3, // Subtle shadow for primary button
                                ),
                                child: const Text(
                                  'Save Schedule', // More descriptive text
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      ],
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    print('printing all recuring ride data as ${widget.recurringDays}');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Enable Recurring Ride'),
            trailing: Switch(
              value: _isRecurring,
              activeColor: AppThemeData.primary300,
              onChanged: (value) {
                setState(() {
                  _isRecurring = value;
                  if (_isRecurring) {
                    _initializeSelectionBasedOnInitialDateTime(); // Re-initialize if turned on
                    // Show bottom sheet when switch is turned on
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _showRecurringOptionsBottomSheet();
                    });
                  } else {
                    // Clear selections if recurring is turned off
                    for (String day in _weekDays) {
                      _daySelection[day] = false;
                    }
                    _dayTimes = {}; // Clear times as well
                    _lastSelectedTime = null;
                  }
                });
                _saveState();
              },
            ),
          ),
          // Show selected days summary when recurring is enabled
          if (_isRecurring) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppThemeData.primary300.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppThemeData.primary300.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.schedule, size: 18),
                      const SizedBox(width: 8),
                      const Text(
                        'Recurring Schedule:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: _showRecurringOptionsBottomSheet,
                        child: const Text('Edit'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_daySelection.values.any((selected) => selected))
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: _weekDays
                          .where((day) => _daySelection[day]!)
                          .map((day) => Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppThemeData.primary300,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '$day ${_dayTimes[day]!.format(context)}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ))
                          .toList(),
                    )
                  else
                    const Text(
                      'No days selected. Tap Edit to configure.',
                      style: TextStyle(color: Colors.grey),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _saveState() {
    // Filter to only include selected days with their times
    final selectedDayTimes = Map<String, String>.fromEntries(
      _dayTimes.entries.where((entry) => _daySelection[entry.key] == true).map((entry) => MapEntry(
        entry.key,
        // Convert TimeOfDay to a consistent string format for storage
        'TimeOfDay(${entry.value.hour.toString().padLeft(2, '0')}:${entry.value.minute.toString().padLeft(2, '0')})',
      )),
    );

    widget.onSelection(
      _isRecurring,
      selectedDayTimes,
      _startDate,
      _endDate,
      _frequency,
    );
  }
}