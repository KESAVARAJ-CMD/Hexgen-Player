import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexgen_booking/core/services/coach_review_api_service.dart';
import 'package:hexgen_booking/features/coach/view_coach_profile_screen.dart';
import 'package:hexgen_booking/services/demo_state.dart';

void main() {
  test('DemoState.mapBackendCoach maps extended coach profile fields', () {
    final mapped = DemoState().mapBackendCoach({
      'id': '8f7348ab-d5d3-5195-a7c9-c6f2c3def0a8',
      'name': 'kesav',
      'display_name': 'kesav',
      'coach_code': 'KS-202',
      'specialization': 'Senior Batting Specialist',
      'experience_years': 6,
      'bio': 'Biomechanics batting mentor.',
      'coaching_philosophy': 'Balance and alignment first.',
      'certification': 'BCCI Level 1 Certified',
      'academy_name': 'HexGen Cricket Arena',
      'specializations': ['Senior Batting Specialist', 'Spin Footwork'],
      'certifications': ['BCCI Level 1 Certified', 'AI Pose Certified'],
      'availability': 'Mon - Fri (9 to 6pm)',
      'target_athletes': 'U15, U19',
      'session_formats': 'Video Reviews, 1-on-1 Net Sessions',
      'coaching_locations': 'Chennai',
      'fee_packages': [
        {
          'title': 'Video Delivery Review',
          'tag': 'MOST POPULAR',
          'price': '₹799 / Review',
          'features': ['Frame-by-frame pose breakdown', 'Voice memo & drill plan'],
          'is_highlighted': true,
        },
      ],
      'awards': ['TNCA Best Youth Batting Coach (2024)'],
    });

    expect(mapped['academyName'], 'HexGen Cricket Arena');
    expect(mapped['specializations'], ['Senior Batting Specialist', 'Spin Footwork']);
    expect(mapped['certifications'], ['BCCI Level 1 Certified', 'AI Pose Certified']);
    expect(mapped['availability'], 'Mon - Fri (9 to 6pm)');
    expect(mapped['targetAthletes'], 'U15, U19');
    expect(mapped['sessionFormats'], 'Video Reviews, 1-on-1 Net Sessions');
    expect(mapped['coachingLocations'], 'Chennai');
    expect(mapped['pricing'], '₹799 / Review');
    expect(mapped['awards'], ['TNCA Best Youth Batting Coach (2024)']);
    expect((mapped['feePackages'] as List).length, 1);
    expect((mapped['feePackages'] as List).first['isHighlighted'], isTrue);
  });

  testWidgets(
    'ViewCoachProfileScreen displays extended coach fields from backend detail and hides empty sections',
    (WidgetTester tester) async {
      final initialCoach = DemoState().mapBackendCoach({
        'id': 'coach-123',
        'name': 'kesav',
        'display_name': 'kesav',
        'specialization': 'Senior Batting Specialist',
        'experience_years': 6,
      });

      await tester.pumpWidget(
        MaterialApp(
          home: ViewCoachProfileScreen(
            coach: initialCoach,
            profileFetcher: (coachId) async {
              expect(coachId, 'coach-123');
              return const CoachReviewApiResult(
                success: true,
                statusCode: 200,
                data: {
                  'id': 'coach-123',
                  'name': 'kesav',
                  'display_name': 'kesav',
                  'specialization': 'Senior Batting Specialist',
                  'experience_years': 6,
                  'academy_name': 'HexGen Cricket Arena',
                  'specializations': ['Senior Batting Specialist', 'Spin Footwork'],
                  'certifications': ['BCCI Level 1 Certified', 'AI Pose Certified'],
                  'availability': 'Mon - Fri (9 to 6pm)',
                  'target_athletes': 'U15, U19',
                  'session_formats': 'Video Reviews, 1-on-1 Net Sessions',
                  'coaching_locations': 'Chennai',
                  'fee_packages': [
                    {
                      'title': 'Video Delivery Review',
                      'tag': 'MOST POPULAR',
                      'price': '₹799 / Review',
                      'features': ['Frame-by-frame pose breakdown'],
                      'is_highlighted': true,
                    },
                  ],
                  'awards': ['TNCA Best Youth Batting Coach (2024)'],
                },
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('HexGen Cricket Arena'), findsWidgets);
      expect(find.text('Spin Footwork'), findsOneWidget);
      expect(find.text('AI Pose Certified'), findsOneWidget);

      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('About the Sessions'),
        250,
        scrollable: scrollable,
      );
      expect(find.text('Mon - Fri (9 to 6pm)'), findsOneWidget);
      expect(find.text('U15, U19'), findsOneWidget);
      expect(find.text('Video Reviews, 1-on-1 Net Sessions'), findsOneWidget);
      expect(find.text('Chennai'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Fee & Packages'),
        250,
        scrollable: scrollable,
      );
      expect(find.text('Video Delivery Review'), findsOneWidget);
      expect(find.text('MOST POPULAR'), findsOneWidget);
      expect(find.text('₹799 / Review'), findsOneWidget);
      expect(find.text('Frame-by-frame pose breakdown'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Awards & Recognitions'),
        250,
        scrollable: scrollable,
      );
      expect(find.text('TNCA Best Youth Batting Coach (2024)'), findsOneWidget);
    },
  );

  testWidgets(
    'ViewCoachProfileScreen omits empty extended sections',
    (WidgetTester tester) async {
      final minimalCoach = DemoState().mapBackendCoach({
        'id': '',
        'name': 'Kavin',
        'specialization': 'Fast Bowling',
      });

      await tester.pumpWidget(
        MaterialApp(
          home: ViewCoachProfileScreen(coach: minimalCoach),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('About the Sessions'), findsNothing);
      expect(find.text('Fee & Packages'), findsNothing);
      expect(find.text('Awards & Recognitions'), findsNothing);
    },
  );
}
