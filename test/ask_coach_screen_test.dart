import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexgen_booking/features/coach/ask_coach_screen.dart';
import 'package:hexgen_booking/features/dashboard/player_dashboard_screen.dart';
import 'package:hexgen_booking/services/demo_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  tearDown(() {
    PlayerDashboardScreen.pendingCoachForSessionAttach = null;
    DemoState().verifiedCoaches.clear();
  });

  testWidgets(
    'AskCoachScreen keeps exact initialCoach (not first coach with empty handle), hides selector when requested, and preserves preferredCoach into Past Sessions',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      DemoState().verifiedCoaches
        ..clear()
        ..addAll([
          {
            'id': '7abdeb7d-ed03-5998-a914-d3e56f00d2ef',
            'name': 'Manoj',
            'handle': '',
            'spec': 'Senior Batting Specialist',
          },
          {
            'id': '538a8633-3dfd-46a6-b5e2-306666432a55',
            'name': 'Coach Praveen',
            'handle': '',
            'spec': 'Batting Biomechanics & Stance',
          },
        ]);

      await tester.pumpWidget(
        MaterialApp(
          home: AskCoachScreen(
            initialCoach: DemoState().verifiedCoaches[1],
            hideCoachSelector: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('CHOOSE COACH'), findsNothing);
      expect(find.text('Get technique advice from Coach Praveen'), findsOneWidget);
      expect(find.text('Get technique advice from Manoj'), findsNothing);
      expect(find.text('Select from Past Sessions'), findsOneWidget);

      await tester.tap(find.text('Select from Past Sessions'));
      await tester.pumpAndSettle();

      expect(find.text('Sessions & Nets'), findsOneWidget);
      expect(find.text('Past Sessions'), findsOneWidget);
      expect(
        PlayerDashboardScreen.pendingCoachForSessionAttach?['name'],
        'Coach Praveen',
      );
    },
  );

  testWidgets(
    'AskCoachScreen opened from Past Sessions with pendingCoach shows Coach Praveen in CHOOSE COACH',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      DemoState().verifiedCoaches
        ..clear()
        ..addAll([
          {
            'id': '7abdeb7d-ed03-5998-a914-d3e56f00d2ef',
            'name': 'Manoj',
            'handle': '',
          },
          {
            'id': '538a8633-3dfd-46a6-b5e2-306666432a55',
            'name': 'Coach Praveen',
            'handle': '',
          },
        ]);

      await tester.pumpWidget(
        MaterialApp(
          home: AskCoachScreen(
            initialCoach: DemoState().verifiedCoaches[1],
            preAttachedSession: 'Session 10 - Drift',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('CHOOSE COACH'), findsOneWidget);
      expect(find.text('Coach Praveen'), findsOneWidget);
      expect(find.text('Manoj'), findsNothing);
      expect(find.text('Session 10 - Drift'), findsOneWidget);
    },
  );

  testWidgets(
    'Tapping Past Sessions from AskCoachScreen inside PlayerDashboardScreen switches to Sessions tab on Past Sessions',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(
        const MaterialApp(
          home: PlayerDashboardScreen(
            playerName: 'Seenu',
            playerId: '1',
            initialIndex: 2,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final navigatorState = tester.state<NavigatorState>(find.byType(Navigator));
      navigatorState.push(
        MaterialPageRoute<void>(
          builder: (_) => const AskCoachScreen(
            initialCoach: {'id': 'coach-123', 'name': 'Coach Praveen'},
            hideCoachSelector: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Select from Past Sessions'));
      await tester.pumpAndSettle();

      expect(find.text('Sessions & Nets'), findsOneWidget);
      expect(find.text('Past Sessions'), findsOneWidget);
      expect(find.text('Booking'), findsOneWidget);
      expect(
        PlayerDashboardScreen.pendingCoachForSessionAttach?['name'],
        'Coach Praveen',
      );
    },
  );
}
