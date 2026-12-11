import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/hexgen_colors.dart';
import '../../core/widgets/hexgen_badge.dart';
import '../../core/widgets/hexgen_button.dart';
import '../../core/widgets/hexgen_card.dart';
import '../../services/demo_state.dart';
import '../coach/coach_feedback_screen.dart';
import 'player_reviews_screen.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  final DemoState _state = DemoState();

  @override
  void initState() {
    super.initState();
    _state.addListener(_onStateChanged);
    _state.syncWithBackend();
  }

  @override
  void dispose() {
    _state.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.iceBlue,
      appBar: AppBar(
        backgroundColor: AppTheme.iceBlue,
        elevation: 0,
        title: const Text(
          'Progress & Journey',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: AppTheme.navyBlue,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.navyBlue, size: 22),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _state.syncWithBackend(force: true),
          color: AppTheme.electricBlue,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
            children: [
              _sectionLabel('LATEST COACH FEEDBACK & PRESCRIPTION'),
              const SizedBox(height: 10),
              _buildLatestCoachFeedbackCard(),
              const SizedBox(height: 24),

              _sectionLabel('ASSIGNED PRACTICE DRILLS'),
              const SizedBox(height: 10),
              _buildAssignedDrillsList(),
              const SizedBox(height: 24),

              _sectionLabel('TECHNICAL EVOLUTION TIMELINE'),
              const SizedBox(height: 10),
              _buildJourneyTimeline(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLatestCoachFeedbackCard() {
    final Map<String, dynamic>? latestReview = _state.allReviews.isNotEmpty ? _state.allReviews.first : null;
    if (latestReview == null) {
      return HexgenCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'No coach reviews yet.',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.navyBlue),
            ),
            const SizedBox(height: 6),
            const Text(
              'Submit a session or question from the Connect tab to receive coach feedback.',
              style: TextStyle(fontSize: 12, color: AppTheme.slateBlue),
            ),
            const SizedBox(height: 14),
            HexgenButton(
              text: 'View Coach Reviews Archive',
              icon: Icons.history_edu_rounded,
              isOutlined: true,
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const PlayerReviewsScreen()));
              },
            ),
          ],
        ),
      );
    }

    final String coachName = (latestReview['coachName'] ?? 'Coach').toString().trim();
    final String coachHandle = (latestReview['coachHandle'] ?? '').toString().trim();
    final String focusText = (latestReview['focus'] ?? '').toString().trim();
    final String questionText = (latestReview['question'] ?? '').toString().trim();
    final String bodyText = focusText.isNotEmpty ? focusText : questionText;
    final String sessionStr = (latestReview['session'] ?? '').toString().trim();
    final String dateStr = (latestReview['date'] ?? '').toString().trim();
    final String statusStr = (latestReview['status'] ?? 'PENDING').toString().toUpperCase();
    final bool isPublished = statusStr == 'PUBLISHED';
    final String subtitle = [
      if (coachHandle.isNotEmpty) coachHandle,
      if (dateStr.isNotEmpty) dateStr,
      if (sessionStr.isNotEmpty) sessionStr,
    ].join(' • ');

    return HexgenCard(
      hasGlow: true,
      hasTopAccent: true,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: HexgenColors.voltGreen.withAlpha(15), shape: BoxShape.circle),
                child: const Icon(Icons.verified_user_rounded, color: HexgenColors.voltGreen, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      coachName.isNotEmpty ? coachName : 'Coach',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppTheme.navyBlue),
                    ),
                    if (subtitle.isNotEmpty)
                      Text(subtitle, style: const TextStyle(fontSize: 11, color: AppTheme.slateBlue)),
                  ],
                ),
              ),
              HexgenBadge(
                label: isPublished ? 'FEEDBACK READY' : 'PENDING',
                variant: isPublished ? HexgenBadgeVariant.volt : HexgenBadgeVariant.primary,
                fontSize: 8.5,
              ),
            ],
          ),
          if (bodyText.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.iceBlue,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.cardBorderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    focusText.isNotEmpty ? 'TECHNICAL FOCUS' : 'QUESTION',
                    style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: AppTheme.electricBlue, letterSpacing: 0.8),
                  ),
                  const SizedBox(height: 4),
                  Text('“$bodyText”', style: const TextStyle(fontSize: 12.5, color: AppTheme.navyBlue, fontStyle: FontStyle.italic, height: 1.4)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          HexgenButton(
            text: 'View All Coach Reviews Archive',
            icon: Icons.history_edu_rounded,
            isOutlined: true,
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const PlayerReviewsScreen()));
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAssignedDrillsList() {
    if (_state.assignedCustomDrills.isEmpty) {
      return HexgenCard(
        padding: const EdgeInsets.all(20),
        child: const Text('No custom drills assigned yet.', style: TextStyle(fontSize: 12, color: AppTheme.slateBlue)),
      );
    }

    return Column(
      children: _state.assignedCustomDrills.map((d) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          child: HexgenCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: AppTheme.electricBlue.withAlpha(15), shape: BoxShape.circle),
                  child: const Icon(Icons.fitness_center_rounded, color: AppTheme.electricBlue, size: 18),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d['title'] ?? '', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: AppTheme.navyBlue)),
                      Text('${d['reps']} • Assigned by ${d['coach']}', style: const TextStyle(fontSize: 11, color: AppTheme.slateBlue)),
                    ],
                  ),
                ),
                const HexgenBadge(
                  label: 'ACTIVE',
                  variant: HexgenBadgeVariant.volt,
                  fontSize: 8.5,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildJourneyTimeline() {
    final reviews = _state.allReviews;
    if (reviews.isEmpty) {
      return HexgenCard(
        padding: const EdgeInsets.all(20),
        child: const Text('No timeline entries yet.', style: TextStyle(fontSize: 12, color: AppTheme.slateBlue)),
      );
    }

    return HexgenCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: List.generate(reviews.length, (idx) {
          final item = reviews[idx];
          final bool isLast = idx == reviews.length - 1;
          final String sessionLabel = (item['session'] ?? '').toString().trim();
          final String topicOrTitle = (item['topic'] ?? '').toString().trim();
          final String focusOrQ = (item['focus'] ?? item['question'] ?? '').toString().trim();
          final String statusStr = (item['status'] ?? 'PENDING').toString().toUpperCase();

          return IntrinsicHeight(
            child: GestureDetector(
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => CoachFeedbackScreen(review: item)));
              },
              child: Row(
                children: [
                  Column(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: statusStr == 'PUBLISHED' ? HexgenColors.voltGreen : AppTheme.electricBlue,
                          shape: BoxShape.circle,
                        ),
                      ),
                      if (!isLast) Expanded(child: Container(width: 2, color: AppTheme.cardBorderColor)),
                    ],
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: isLast ? 0 : 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (sessionLabel.isNotEmpty) ...[
                            Text(
                              sessionLabel,
                              style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w900, color: AppTheme.electricBlue, letterSpacing: 0.8),
                            ),
                            const SizedBox(height: 3),
                          ],
                          Text(
                            topicOrTitle.isNotEmpty ? topicOrTitle : (item['coachName'] ?? 'Coach Review').toString(),
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppTheme.navyBlue),
                          ),
                          if (focusOrQ.isNotEmpty)
                            Text(
                              focusOrQ,
                              style: const TextStyle(fontSize: 12, color: AppTheme.slateBlue, fontWeight: FontWeight.w500),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded, color: AppTheme.slateBlue, size: 14),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _sectionLabel(String label) {
    return Row(
      children: [
        Container(width: 3, height: 12, decoration: BoxDecoration(color: AppTheme.electricBlue, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: AppTheme.slateBlue, letterSpacing: 1.2)),
      ],
    );
  }
}
