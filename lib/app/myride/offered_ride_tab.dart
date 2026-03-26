import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:poolmate/app/offer_ride/offer_ride.dart';
import 'package:poolmate/themes/app_them_data.dart';
import 'package:poolmate/utils/dark_theme_provider.dart';

class OfferedRideTab extends StatefulWidget {
  const OfferedRideTab({super.key});

  @override
  State<OfferedRideTab> createState() => _OfferedRideTabState();
}

class _OfferedRideTabState extends State<OfferedRideTab> {
  int selectedIndex = 0; // 0 for 'To Me', 1 for 'By Me'

  @override
  Widget build(BuildContext context) {
    final themeChange = Provider.of<DarkThemeProvider>(context);
    
    return Column(
      children: [
        // Custom Toggle Button
        Container(
          margin: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: themeChange.getThem() 
                ? AppThemeData.grey800 
                : AppThemeData.grey200,
            borderRadius: BorderRadius.circular(25),
          ),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => selectedIndex = 0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: selectedIndex == 0 
                          ? AppThemeData.primary300 
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.call_received,
                          size: 18,
                          color: selectedIndex == 0 
                              ? Colors.white 
                              : (themeChange.getThem() 
                                  ? AppThemeData.grey300 
                                  : AppThemeData.grey600),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Offered To Me',
                          style: TextStyle(
                            color: selectedIndex == 0 
                                ? Colors.white 
                                : (themeChange.getThem() 
                                    ? AppThemeData.grey300 
                                    : AppThemeData.grey600),
                            fontWeight: selectedIndex == 0 
                                ? FontWeight.bold 
                                : FontWeight.normal,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => selectedIndex = 1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: selectedIndex == 1 
                          ? AppThemeData.primary300 
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.call_made,
                          size: 18,
                          color: selectedIndex == 1 
                              ? Colors.white 
                              : (themeChange.getThem() 
                                  ? AppThemeData.grey300 
                                  : AppThemeData.grey600),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Offered By Me',
                          style: TextStyle(
                            color: selectedIndex == 1 
                                ? Colors.white 
                                : (themeChange.getThem() 
                                    ? AppThemeData.grey300 
                                    : AppThemeData.grey600),
                            fontWeight: selectedIndex == 1 
                                ? FontWeight.bold 
                                : FontWeight.normal,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        
        // Content based on selection
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: selectedIndex == 0
                ? OfferedRidesScreen(
                    key: const ValueKey('toUser'),
                    userId: '', 
                    viewType: 'toUser',
                  )
                : OfferedRidesScreen(
                    key: const ValueKey('byDriver'),
                    userId: '', 
                    viewType: 'byDriver',
                  ),
          ),
        ),
      ],
    );
  }
}