import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexgen_booking/features/coach/coach_feedback_screen.dart';

void main() {
  testWidgets(
    'CoachFeedbackScreen renders Voice Memo and Visual Evidence when media URLs are present',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: CoachFeedbackScreen(
            review: {
              'coachName': 'Coach Kavin',
              'coachHandle': '@kavin',
              'strength': 'Solid base and front foot balance.',
              'focus': 'Keep head still over the ball at impact.',
              'note': 'Observation: Good elbow lift',
              'drill': '3x15 shadow drives',
              'audioUrl': 'https://r2.example.com/audio.m4a',
              'audioDurationSeconds': 28,
              'snapFrameUrl': 'https://r2.example.com/snap.png',
              'referenceImageUrl': 'https://r2.example.com/ref.jpg',
            },
          ),
        ),
      );
      await tester.pump();

      expect(find.text('COACH VOICE MEMO'), findsOneWidget);
      expect(find.text('COACH AUDIO NOTE'), findsOneWidget);
      expect(find.text('00:00 / 00:28'), findsOneWidget);
      expect(find.text('VISUAL EVIDENCE & COMPARISON'), findsOneWidget);
      expect(find.text('YOUR SNAPPED FRAME'), findsOneWidget);
      expect(find.text('PRO REFERENCE'), findsOneWidget);
    },
  );

  testWidgets(
    'CoachFeedbackScreen omits media sections for text-only reviews',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: CoachFeedbackScreen(
            review: {
              'coachName': 'Coach Kavin',
              'strength': 'Good timing',
              'focus': 'Watch the seam',
              'note': '',
              'drill': 'Net drills',
            },
          ),
        ),
      );
      await tester.pump();

      expect(find.text('COACH VOICE MEMO'), findsNothing);
      expect(find.text('VISUAL EVIDENCE & COMPARISON'), findsNothing);
      expect(find.text('Good timing'), findsOneWidget);
    },
  );
}
