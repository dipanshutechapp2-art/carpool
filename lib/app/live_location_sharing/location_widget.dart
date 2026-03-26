import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:poolmate/themes/app_them_data.dart';

class LocationSharingIndicator extends StatelessWidget {
  final bool isSharing;
  final bool isDarkMode;
  final VoidCallback onTap;

  const LocationSharingIndicator({
    Key? key,
    required this.isSharing,
    required this.isDarkMode,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (!isSharing) return const SizedBox.shrink();
    
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isDarkMode ? AppThemeData.grey700 : AppThemeData.grey200,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: AppThemeData.warning300,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: AppThemeData.warning300,
                borderRadius: BorderRadius.circular(4),
              ),
              child: _PulsingDot(
                color: AppThemeData.warning300,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                "Live location is being shared",
                style: TextStyle(
                  color: isDarkMode ? AppThemeData.grey100 : AppThemeData.grey800,
                  fontFamily: AppThemeData.medium,
                  fontSize: 14,
                ),
              ),
            ),
            Icon(
              Icons.keyboard_arrow_right,
              color: isDarkMode ? AppThemeData.grey100 : AppThemeData.grey800,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}

// Pulsing animation for the live sharing indicator
class _PulsingDot extends StatefulWidget {
  final Color color;

  const _PulsingDot({
    Key? key,
    required this.color,
  }) : super(key: key);

  @override
  _PulsingDotState createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    
    _animation = Tween<double>(begin: 0.5, end: 1.0).animate(_animationController);
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: widget.color.withOpacity(_animation.value),
            borderRadius: BorderRadius.circular(4),
            boxShadow: [
              BoxShadow(
                color: widget.color.withOpacity(_animation.value * 0.5),
                blurRadius: 8 * _animation.value,
                spreadRadius: 2 * _animation.value,
              ),
            ],
          ),
        );
      },
    );
  }
}