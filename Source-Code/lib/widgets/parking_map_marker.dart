import 'package:material_ui/material_ui.dart';

import '../models/parking_location.dart';
import '../theme/app_colors.dart';

/// Visually distinct map marker for Available, Limited, and Full facilities.
class ParkingMapMarker extends StatelessWidget {
  const ParkingMapMarker({
    super.key,
    required this.location,
    required this.isSelected,
    required this.onTap,
  });

  final ParkingLocation location;
  final bool isSelected;
  final VoidCallback onTap;

  Color _statusColor() {
    if (!location.isAvailable) return AppColors.error;
    if (location.isLowAvailability) return AppColors.warning;
    return AppColors.success;
  }

  IconData _statusIcon() {
    if (!location.isAvailable) return Icons.block_rounded;
    if (location.isLowAvailability) return Icons.timelapse_rounded;
    return Icons.local_parking_rounded;
  }

  String _badgeText() {
    if (!location.isAvailable) return 'FULL';
    return '${location.availableSlots}';
  }

  String _statusLabel() {
    if (!location.isAvailable) return 'Full';
    if (location.isLowAvailability) return 'Limited';
    return 'Available';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final badgeColor = _statusColor();
    final isFull = !location.isAvailable;

    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '${location.name}, ${_statusLabel()}, ${location.availableSlots} of ${location.totalSlots} slots available',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          scale: isSelected ? 1.2 : 1.0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: EdgeInsets.symmetric(
                  horizontal: isSelected ? 10 : 8,
                  vertical: isSelected ? 6 : 5,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? colors.surface : badgeColor,
                  borderRadius: BorderRadius.circular(isFull ? 8 : 999),
                  border: Border.all(
                    color: isSelected ? badgeColor : Colors.white,
                    width: isSelected ? 2.5 : 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (isSelected ? badgeColor : Colors.black)
                          .withValues(alpha: isSelected ? 0.32 : 0.2),
                      blurRadius: isSelected ? 12 : 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _statusIcon(),
                      size: 13,
                      color: isSelected ? badgeColor : Colors.white,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _badgeText(),
                      style: TextStyle(
                        fontSize: isFull ? 10 : 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: isFull ? 0.4 : 0,
                        color: isSelected ? badgeColor : Colors.white,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
              CustomPaint(
                size: const Size(10, 6),
                painter: _MarkerPointerPainter(
                  color: isSelected ? badgeColor : Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MarkerPointerPainter extends CustomPainter {
  const _MarkerPointerPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_MarkerPointerPainter oldDelegate) =>
      oldDelegate.color != color;
}
