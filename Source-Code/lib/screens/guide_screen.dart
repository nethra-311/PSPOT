import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../models/parking_booking.dart';
import '../providers/parking_booking_controller.dart';
import '../repositories/guide_repository.dart';
import '../repositories/parking_repository.dart';
import '../theme/app_colors.dart';
import '../widgets/admin_charts.dart';
import '../widgets/offline_backup_sheet.dart';
import '../widgets/section_info_card.dart';
import 'manage_locations_screen.dart';
import 'manage_slots_screen.dart';

class GuideScreen extends StatefulWidget {
  const GuideScreen({
    super.key,
    this.repository = const StaticGuideRepository(),
    this.parkingRepository = const DemoParkingRepository(),
    this.bookingController,
    this.onNavigateToTab,
  });

  final GuideRepository repository;
  final ParkingRepository parkingRepository;
  final ParkingBookingController? bookingController;
  final ValueChanged<int>? onNavigateToTab;

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> {
  @override
  void initState() {
    super.initState();
    widget.bookingController?.addListener(_onDataChanged);
  }

  @override
  void dispose() {
    widget.bookingController?.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tips = widget.repository.getTips();

    final locations = widget.bookingController?.getLocations() ??
        widget.parkingRepository.getLocations();
    final bookings =
        widget.bookingController?.bookings ?? const <ParkingBooking>[];

    final totalSlots =
        locations.fold<int>(0, (sum, loc) => sum + loc.totalSlots);
    final availableSlots =
        locations.fold<int>(0, (sum, loc) => sum + loc.availableSlots);
    final occupiedSlots = totalSlots - availableSlots;
    final occupancyPct =
        totalSlots == 0 ? 0 : ((occupiedSlots / totalSlots) * 100).round();
    final openLots = locations.where((loc) => loc.isAvailable).length;

    final activeCount =
        bookings.where((b) => b.statusAt() == BookingStatus.active).length;
    final completedCount =
        bookings.where((b) => b.statusAt() == BookingStatus.completed).length;
    final cancelledCount =
        bookings.where((b) => b.statusAt() == BookingStatus.cancelled).length;
    final estimatedRevenue = bookings
        .where((b) => !b.isCancelled)
        .fold<int>(0, (sum, b) => sum + b.totalChargeInr);

    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.guideTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppConstants.screenHorizontalPadding,
          AppConstants.spacingXs,
          AppConstants.screenHorizontalPadding,
          AppConstants.screenBottomPadding,
        ),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: colors.primaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: colors.primary.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.analytics_outlined,
                  size: 16,
                  color: colors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Live admin statistics · Local demo data layer',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          Text('Key metrics', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppConstants.spacingSm + 2),
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 680;
              return GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: isWide ? 4 : 2,
                mainAxisSpacing: AppConstants.spacingSm + 4,
                crossAxisSpacing: AppConstants.spacingSm + 4,
                childAspectRatio: isWide ? 1.4 : 1.32,
                children: [
                  _StatCard(
                    icon: Icons.location_city_rounded,
                    label: 'Locations',
                    value: '${locations.length}',
                    helper: '$openLots open now',
                    accent: colors.primary,
                  ),
                  _StatCard(
                    icon: Icons.local_parking_rounded,
                    label: 'Available slots',
                    value: '$availableSlots',
                    helper: 'of $totalSlots total',
                    accent: AppColors.success,
                  ),
                  _StatCard(
                    icon: Icons.pie_chart_outline_rounded,
                    label: 'Occupancy',
                    value: '$occupancyPct%',
                    helper: '$occupiedSlots occupied',
                    accent: occupancyPct >= 80
                        ? AppColors.warning
                        : colors.secondary,
                  ),
                  _StatCard(
                    icon: Icons.confirmation_number_outlined,
                    label: 'Bookings',
                    value: '${bookings.length}',
                    helper: '₹$estimatedRevenue est. rev.',
                    accent: colors.tertiary,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: AppConstants.spacingLg),
          Text('Quick actions', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppConstants.spacingSm + 2),
          SectionInfoCard(
            icon: Icons.map_outlined,
            title: 'Manage locations',
            subtitle: 'Add, edit, or remove Coimbatore parking locations',
            onTap: widget.bookingController != null
                ? () => ManageLocationsScreen.push(
                      context,
                      bookingController: widget.bookingController!,
                    )
                : widget.onNavigateToTab != null
                    ? () => widget.onNavigateToTab!(AppConstants.mapTabIndex)
                    : null,
          ),
          const SizedBox(height: AppConstants.spacingSm),
          SectionInfoCard(
            icon: Icons.grid_view_rounded,
            title: 'Manage slots & availability',
            subtitle: 'Add bays, toggle availability, and configure hourly rates',
            onTap: widget.bookingController != null
                ? () => ManageSlotsScreen.push(
                      context,
                      bookingController: widget.bookingController!,
                    )
                : widget.onNavigateToTab != null
                    ? () => widget.onNavigateToTab!(
                          AppConstants.availabilityTabIndex,
                        )
                    : null,
          ),
          const SizedBox(height: AppConstants.spacingSm),
          SectionInfoCard(
            icon: Icons.receipt_long_outlined,
            title: 'Manage bookings',
            subtitle: 'Review active, completed, and cancelled reservations',
            onTap: widget.onNavigateToTab != null
                ? () => widget.onNavigateToTab!(AppConstants.bookingTabIndex)
                : null,
          ),
          if (widget.bookingController != null) ...[
            const SizedBox(height: AppConstants.spacingSm),
            SectionInfoCard(
              icon: Icons.save_alt_rounded,
              title: 'Backup & restore data',
              subtitle:
                  'Export or restore local locations, slots, and bookings as JSON',
              onTap: () => OfflineBackupSheet.show(
                context,
                bookingController: widget.bookingController!,
              ),
            ),
          ],
          const SizedBox(height: AppConstants.spacingLg),
          Text('Analytics', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppConstants.spacingSm + 2),
          OccupancyBarChartCard(locations: locations),
          const SizedBox(height: AppConstants.spacingSm + 4),
          BookingBreakdownCard(
            activeCount: activeCount,
            completedCount: completedCount,
            cancelledCount: cancelledCount,
          ),
          const SizedBox(height: AppConstants.spacingLg),
          Text(
            AppConstants.guidePlaceholder,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: AppConstants.spacingSm + 2),
          for (var i = 0; i < tips.length; i++) ...[
            if (i > 0) const SizedBox(height: AppConstants.spacingSm),
            SectionInfoCard(
              icon: Icons.tips_and_updates_outlined,
              title: tips[i].title,
              subtitle: tips[i].description,
            ),
          ],
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.helper,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final String value;
  final String helper;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontSize: 24,
                    color: accent,
                    height: 1.05,
                  ),
                ),
              ),
            ),
            Text(
              helper,
              style: theme.textTheme.bodyMedium?.copyWith(fontSize: 11.5),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
