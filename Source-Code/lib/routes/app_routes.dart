import '../core/constants/app_constants.dart';

/// Centralized route names and safe tab-index resolution for ParkSpot.
abstract final class AppRoutes {
  static const String map = '/map';
  static const String availability = '/availability';
  static const String booking = '/booking';
  static const String admin = '/admin';

  static const Map<String, int> tabIndices = {
    map: AppConstants.mapTabIndex,
    availability: AppConstants.availabilityTabIndex,
    booking: AppConstants.bookingTabIndex,
    admin: AppConstants.adminTabIndex,
  };

  /// Returns a valid tab index in `[0, AppConstants.tabCount - 1]`.
  static int resolveTabIndex(int? index) {
    if (index == null || index < 0 || index >= AppConstants.tabCount) {
      return AppConstants.mapTabIndex;
    }
    return index;
  }

  /// Returns the tab index for a known route name, or [AppConstants.mapTabIndex].
  static int tabIndexForRoute(String? routeName) {
    return tabIndices[routeName] ?? AppConstants.mapTabIndex;
  }
}
