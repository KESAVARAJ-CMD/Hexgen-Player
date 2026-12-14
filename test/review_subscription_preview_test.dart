import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexgen_booking/features/subscription/review_subscription_preview_screen.dart';
import 'package:hexgen_booking/screens/profile_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'ReviewSubscriptionPreviewScreen selects review pack and previews checkout',
    (WidgetTester tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          home: ReviewSubscriptionPreviewScreen(playerName: 'Seenu'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Coach Review Subscription'), findsOneWidget);
      expect(find.text('10 Reviews'), findsOneWidget);
      expect(find.text('20 Reviews'), findsOneWidget);
      expect(find.text('50 Reviews'), findsOneWidget);
      expect(find.text('CONTINUE • ₹ 1,799'), findsOneWidget);

      await tester.tap(find.text('50 Reviews'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('CONTINUE • ₹ 3,999'));
      await tester.pumpAndSettle();

      expect(find.text('Checkout'), findsOneWidget);
      expect(find.text('Seenu'), findsOneWidget);
      expect(find.text('₹ 4,029'), findsOneWidget);

      await tester.tap(find.text('PROCEED TO PAY'));
      await tester.pumpAndSettle();
      expect(find.text('End of subscription preview.'), findsOneWidget);
    },
  );

  testWidgets(
    'ProfileScreen shows Subscription directly below Favorites and opens demo preview',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(600, 1000);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ProfileScreen(
              name: 'Seenu',
              id: '101',
              showTopBar: false,
              showBottomNavBar: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Subscription'),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      final favY = tester.getCenter(find.text('Favorites')).dy;
      final subY = tester.getCenter(find.text('Subscription')).dy;
      final switchY =
          tester.getCenter(find.text('Switch Player Profile')).dy;
      expect(subY, greaterThan(favY));
      expect(subY, lessThan(switchY));

      await tester.tap(find.text('Subscription'));
      await tester.pumpAndSettle();

      expect(find.text('Coach Review Subscription'), findsOneWidget);
    },
  );
}
