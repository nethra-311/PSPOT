import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/app.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('App shell renders main navigation destinations', (tester) async {
    await tester.pumpWidget(const RainWaterApp());
    await tester.pump();

    expect(find.text('PARKSPOT'), findsOneWidget);
    expect(find.text('Map'), findsOneWidget);
    expect(find.text('Availability'), findsOneWidget);
    expect(find.text('Booking'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
  });

  testWidgets('Tapping tabs switches views and system back returns',
      (tester) async {
    await tester.pumpWidget(const RainWaterApp());
    await tester.pump();

    await tester.tap(find.text('Availability'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Demo data · Simulated parking availability for Coimbatore'),
        findsOneWidget);

    await tester.tap(find.text('Booking'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('No bookings yet'), findsOneWidget);

    await tester.tap(find.text('Admin'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Admin Dashboard'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('No bookings yet'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Demo data · Simulated parking availability for Coimbatore'),
        findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('PARKSPOT'), findsOneWidget);
  });
}
