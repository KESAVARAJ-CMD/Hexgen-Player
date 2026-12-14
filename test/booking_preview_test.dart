import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexgen_booking/features/dashboard/player_dashboard_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Booking opens first and previews venue, slots and checkout', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const MaterialApp(
        home: PlayerDashboardScreen(playerName: 'Rahul Kumar', playerId: '123'),
      ),
    );
    await tester.pumpAndSettle();

    final tabPositions = [
      for (final label in ['Booking', 'Sessions', 'Connect', 'Profile'])
        tester.getCenter(find.text(label)).dx,
    ];
    expect(tabPositions, orderedEquals([...tabPositions]..sort()));
    expect(find.text('One6 sports arena'), findsOneWidget);

    await tester.tap(find.text('BOOK'));
    await tester.pumpAndSettle();
    expect(find.text('Amenities'), findsOneWidget);

    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Cricket'))
          .selected,
      isTrue,
    );
    await tester.tap(find.widgetWithText(ChoiceChip, 'Basketball'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Basketball'))
          .selected,
      isTrue,
    );

    await tester.tap(find.text('BOOK NOW!'));
    await tester.pumpAndSettle();
    expect(find.text('Select Date'), findsOneWidget);
    expect(find.text('Basketball'), findsOneWidget);
    expect(
      tester
          .widget<FilterChip>(find.widgetWithText(FilterChip, '6:00').first)
          .onSelected,
      isNull,
    );
    await tester.tap(find.widgetWithText(FilterChip, '11:00').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('BOOK YOUR SLOTS'));
    await tester.pumpAndSettle();
    expect(find.text('Checkout'), findsOneWidget);
    expect(find.text('₹ 3,030'), findsOneWidget);

    await tester.tap(find.text('PROCEED TO PAY'));
    await tester.pumpAndSettle();
    expect(find.text('End of booking preview.'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Select Time'), findsOneWidget);
  });
}
