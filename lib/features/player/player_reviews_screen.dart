import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/hexgen_badge.dart';
import '../../core/widgets/hexgen_button.dart';
import '../../core/widgets/hexgen_card.dart';
import '../../services/demo_state.dart';
import '../coach/coach_feedback_screen.dart';

class PlayerReviewsScreen extends StatefulWidget {
  const PlayerReviewsScreen({super.key});

  @override
  State<PlayerReviewsScreen> createState() => _PlayerReviewsScreenState();
}

class _PlayerReviewsScreenState extends State<PlayerReviewsScreen> {
  final DemoState _state = DemoState();
  String _selectedStatusFilter = 'ALL';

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
    const filters = ['ALL', 'PUBLISHED', 'PENDING'];

    final filtered = _state.allReviews.where((rev) {
      if (_selectedStatusFilter == 'ALL') return true;
      return (rev['status']?.toString().toUpperCase() ?? '') == _selectedStatusFilter;
    }).toList();

    return Scaffold(
      backgroundColor: AppTheme.iceBlue,
      body: Stack(
        children: [
          // 1. Top Soft Canopy Header
          Positioned(
            top: 0, left: 0, right: 0,
            height: 170,
            child: Container(
              decoration: const BoxDecoration(
                gradient: AppTheme.primaryCtaGradient,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            behavior: HitTestBehavior.opaque,
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                              child: Icon(Icons.arrow_back_rounded, color: Colors.white, size: 24),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'COACH FEEDBACK ARCHIVE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const HexgenBadge(
                            label: 'ARCHIVE',
                            variant: HexgenBadgeVariant.volt,
                            fontSize: 9,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.only(left: 36),
                        child: Text(
                          'Technical prescriptions & review requests from cloud',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 2. Main Content
          Positioned.fill(
            top: 125,
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  // Filter Pills Row
                  SizedBox(
                    height: 38,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      itemCount: filters.length,
                      itemBuilder: (context, index) {
                        final filter = filters[index];
                        final bool active = _selectedStatusFilter == filter;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedStatusFilter = filter),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              gradient: active ? AppTheme.primaryCtaGradient : null,
                              color: !active ? AppTheme.pureWhite : null,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: active ? Colors.transparent : AppTheme.cardBorderColor,
                                width: 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.navyBlue.withValues(alpha: 0.05),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              filter,
                              style: TextStyle(
                                color: active ? Colors.white : AppTheme.navyBlue,
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Reviews List
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () => _state.syncWithBackend(force: true),
                      color: AppTheme.electricBlue,
                      child: filtered.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: const [
                                SizedBox(height: 80),
                                Center(
                                  child: Text(
                                    'NO REVIEWS FOUND',
                                    style: TextStyle(
                                      color: AppTheme.slateBlue,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.symmetric(horizontal: 18),
                              itemCount: filtered.length,
                              itemBuilder: (context, index) {
                                final rev = filtered[index];
                                final statusStr = (rev['status']?.toString().toUpperCase() ?? 'PENDING');
                                final isPublished = statusStr == 'PUBLISHED';
                                final coachName = (rev['coachName'] ?? 'Coach').toString().trim();
                                final coachHandle = (rev['coachHandle'] ?? '').toString().trim();
                                final dateStr = (rev['date'] ?? '').toString().trim();
                                final metaSubtitle = [
                                  if (coachHandle.isNotEmpty) coachHandle,
                                  if (dateStr.isNotEmpty) dateStr,
                                ].join(' • ');
                                final focusText = (rev['focus'] ?? '').toString().trim();
                                final questionText = (rev['question'] ?? '').toString().trim();
                                final displaySummary = focusText.isNotEmpty ? focusText : questionText;
                                final drillText = (rev['drill'] ?? '').toString().trim();
                                final sessionText = (rev['session'] ?? '').toString().trim();

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 14),
                                  child: HexgenCard(
                                    hasGlow: true,
                                    hasTopAccent: index == 0,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: AppTheme.iceBlue,
                                                shape: BoxShape.circle,
                                                border: Border.all(color: AppTheme.cardBorderColor),
                                              ),
                                              child: const Icon(Icons.verified_user_rounded, color: AppTheme.electricBlue, size: 20),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                    children: [
                                                      Expanded(
                                                        child: Text(
                                                          coachName.isNotEmpty ? coachName : 'Coach',
                                                          style: const TextStyle(
                                                            color: AppTheme.navyBlue,
                                                            fontSize: 15,
                                                            fontWeight: FontWeight.w900,
                                                          ),
                                                          overflow: TextOverflow.ellipsis,
                                                        ),
                                                      ),
                                                      HexgenBadge(
                                                        label: statusStr,
                                                        variant: isPublished
                                                            ? HexgenBadgeVariant.volt
                                                            : HexgenBadgeVariant.primary,
                                                        fontSize: 8.5,
                                                      ),
                                                    ],
                                                  ),
                                                  if (metaSubtitle.isNotEmpty) ...[
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      metaSubtitle,
                                                      style: const TextStyle(
                                                        color: AppTheme.slateBlue,
                                                        fontSize: 11,
                                                        fontWeight: FontWeight.w600,
                                                      ),
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (displaySummary.isNotEmpty || drillText.isNotEmpty) ...[
                                          const SizedBox(height: 14),
                                          Container(
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: AppTheme.iceBlue,
                                              borderRadius: BorderRadius.circular(12),
                                              border: Border.all(color: AppTheme.lightBlue),
                                            ),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                if (displaySummary.isNotEmpty) ...[
                                                  Text(
                                                    focusText.isNotEmpty ? 'TECHNICAL FOCUS' : 'QUESTION',
                                                    style: const TextStyle(
                                                      color: AppTheme.electricBlue,
                                                      fontSize: 9,
                                                      fontWeight: FontWeight.w900,
                                                      letterSpacing: 0.8,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 3),
                                                  Text(
                                                    displaySummary,
                                                    style: const TextStyle(
                                                      color: AppTheme.navyBlue,
                                                      fontSize: 12.5,
                                                      fontWeight: FontWeight.w700,
                                                      height: 1.3,
                                                    ),
                                                  ),
                                                ],
                                                if (drillText.isNotEmpty) ...[
                                                  if (displaySummary.isNotEmpty) const SizedBox(height: 10),
                                                  const Text(
                                                    'ASSIGNED DRILL',
                                                    style: TextStyle(
                                                      color: AppTheme.electricBlue,
                                                      fontSize: 9,
                                                      fontWeight: FontWeight.w900,
                                                      letterSpacing: 0.8,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 3),
                                                  Row(
                                                    children: [
                                                      const Icon(Icons.fitness_center_rounded, color: AppTheme.electricBlue, size: 14),
                                                      const SizedBox(width: 6),
                                                      Expanded(
                                                        child: Text(
                                                          drillText,
                                                          style: const TextStyle(
                                                            color: AppTheme.navyBlue,
                                                            fontSize: 12,
                                                            fontWeight: FontWeight.w800,
                                                          ),
                                                          overflow: TextOverflow.ellipsis,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 14),
                                        HexgenButton(
                                          text: sessionText.isNotEmpty
                                              ? 'OPEN REPORT ($sessionText)'
                                              : 'OPEN REPORT',
                                          icon: Icons.analytics_rounded,
                                          onPressed: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(builder: (_) => CoachFeedbackScreen(review: rev)),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
