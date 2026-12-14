import 'package:flutter/material.dart';
import '../../core/services/coach_review_api_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/cyber_glass_backdrop.dart';
import '../../services/demo_state.dart';
import 'ask_coach_screen.dart';

class ViewCoachProfileScreen extends StatefulWidget {
  final Map<String, dynamic> coach;
  final Future<CoachReviewApiResult<Map<String, dynamic>>> Function(
    String coachId,
  )? profileFetcher;

  const ViewCoachProfileScreen({
    super.key,
    required this.coach,
    this.profileFetcher,
  });

  @override
  State<ViewCoachProfileScreen> createState() => _ViewCoachProfileScreenState();
}

class _ViewCoachProfileScreenState extends State<ViewCoachProfileScreen> {
  late Map<String, dynamic> _coach;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _coach = Map<String, dynamic>.from(widget.coach);
    _fetchCoachDetails();
  }

  Future<void> _fetchCoachDetails() async {
    final coachId = (_coach['id'] ?? '').toString().trim();
    if (coachId.isEmpty) return;

    setState(() => _isLoading = true);
    final fetcher =
        widget.profileFetcher ?? CoachReviewApiService().fetchCoachProfile;
    final res = await fetcher(coachId);
    if (!mounted) return;

    Map<String, dynamic>? rawCoach;
    if (res.success && res.data != null) {
      rawCoach = res.data!;
    } else if (widget.profileFetcher == null) {
      final listRes = await CoachReviewApiService().fetchCoaches();
      if (!mounted) return;
      if (listRes.success && listRes.data != null) {
        final match = listRes.data!.where(
          (c) => (c['id'] ?? c['coach_id'] ?? '').toString().trim() == coachId,
        );
        if (match.isNotEmpty) {
          rawCoach = match.first;
        }
      }
    }

    if (rawCoach != null) {
      final mapped = DemoState().mapBackendCoach(rawCoach);
      setState(() {
        final merged = Map<String, dynamic>.from(_coach);
        mapped.forEach((key, value) {
          if (value is String) {
            if (value.isNotEmpty || (merged[key] ?? '').toString().isEmpty) {
              merged[key] = value;
            }
          } else if (value is List) {
            if (value.isNotEmpty || merged[key] == null) {
              merged[key] = value;
            }
          } else if (value != null) {
            merged[key] = value;
          }
        });
        _coach = merged;
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  List<String> _stringList(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  List<Map<String, dynamic>> _feePackagesList(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .where((p) =>
            (p['title'] ?? '').toString().trim().isNotEmpty ||
            (p['price'] ?? '').toString().trim().isNotEmpty)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final String rawName = (_coach['name'] ?? '').toString().trim();
    final String name = rawName.isNotEmpty ? rawName : 'Coach';
    final String cleaned = name
        .replaceAll(RegExp(r'^coach\s+', caseSensitive: false), '')
        .trim();
    final String initial = cleaned.isNotEmpty
        ? cleaned[0].toUpperCase()
        : (name.isNotEmpty ? name[0].toUpperCase() : 'C');
    final String handle = (_coach['handle'] ?? '').toString().trim();
    final String spec =
        (_coach['spec'] ?? _coach['role'] ?? '').toString().trim();
    final String exp =
        (_coach['exp'] ?? _coach['experience'] ?? '').toString().trim();
    final String rating = (_coach['rating'] ?? '').toString().trim();
    final String status = (_coach['status'] ?? '').toString().trim();
    final bool isOnline = status == 'ONLINE NOW';
    final String? assetPath = _coach['assetImage'] as String?;
    final String? imageUrl = _coach['image'] as String?;
    final String? coverPhotoUrl = _coach['coverPhotoUrl'] as String?;
    final String bio = (_coach['bio'] ?? '').toString().trim();
    final String philosophy =
        (_coach['coachingPhilosophy'] ?? '').toString().trim();
    final String certification =
        (_coach['certification'] ?? '').toString().trim();

    final String academyName = (_coach['academyName'] ?? '').toString().trim();
    final List<String> specializations =
        _stringList(_coach['specializations']);
    final List<String> certifications =
        _stringList(_coach['certifications']);
    final String availability =
        (_coach['availability'] ?? '').toString().trim();
    final String targetAthletes =
        (_coach['targetAthletes'] ?? '').toString().trim();
    final String sessionFormats =
        (_coach['sessionFormats'] ?? '').toString().trim();
    final String coachingLocations =
        (_coach['coachingLocations'] ?? '').toString().trim();
    final List<Map<String, dynamic>> feePackages =
        _feePackagesList(_coach['feePackages']);
    final List<String> awards = _stringList(_coach['awards']);

    final List<String> effectiveSpecializations = [
      if (spec.isNotEmpty) spec,
      ...specializations.where(
        (s) => s.toLowerCase() != spec.toLowerCase(),
      ),
    ];
    final List<String> effectiveCertifications = certifications.isNotEmpty
        ? certifications
        : (certification.isNotEmpty ? [certification] : const []);

    final bool hasAboutCard = bio.isNotEmpty ||
        effectiveSpecializations.isNotEmpty ||
        philosophy.isNotEmpty ||
        academyName.isNotEmpty ||
        effectiveCertifications.isNotEmpty;

    final List<({IconData icon, String label, String value})> sessionRows = [
      if (availability.isNotEmpty)
        (
          icon: Icons.calendar_month_rounded,
          label: 'Availability',
          value: availability,
        ),
      if (targetAthletes.isNotEmpty)
        (
          icon: Icons.group_rounded,
          label: 'Target Athletes',
          value: targetAthletes,
        ),
      if (sessionFormats.isNotEmpty)
        (
          icon: Icons.video_camera_front_rounded,
          label: 'Session Formats',
          value: sessionFormats,
        ),
      if (coachingLocations.isNotEmpty)
        (
          icon: Icons.location_on_rounded,
          label: 'Coaching Locations',
          value: coachingLocations,
        ),
    ];

    Widget avatarFallback() => Container(
          color: AppTheme.electricBlue,
          alignment: Alignment.center,
          child: Text(
            initial,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
        );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: CyberGlassBackdrop(
        showOrbs: false,
        child: SafeArea(
          child: Column(
            children: [
              // ── Top App Bar ───────────────────────────────────────────────
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      behavior: HitTestBehavior.opaque,
                      child: const Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                        child: Icon(
                          Icons.arrow_back_rounded,
                          color: AppTheme.navyBlue,
                          size: 24,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Coach Profile',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.navyBlue,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    if (_isLoading)
                      const Padding(
                        padding: EdgeInsets.only(right: 8),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppTheme.electricBlue,
                          ),
                        ),
                      ),
                    // Verified Badge Pill
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFA7F3D0)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_rounded,
                            size: 14,
                            color: Color(0xFF059669),
                          ),
                          SizedBox(width: 4),
                          Text(
                            'VERIFIED',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF059669),
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ── Scrollable Body ───────────────────────────────────────────
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _fetchCoachDetails,
                  color: AppTheme.electricBlue,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 36),
                    children: [
                      if (coverPhotoUrl != null &&
                          coverPhotoUrl.isNotEmpty) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.network(
                            coverPhotoUrl,
                            height: 140,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                const SizedBox.shrink(),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // 1. Hero Coach Identity Card
                      _buildContainer(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Avatar
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Container(
                                      width: 68,
                                      height: 68,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: const Color(0xFFD6E4F8),
                                          width: 2,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFF0057FF)
                                                .withValues(alpha: 0.2),
                                            blurRadius: 10,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: ClipOval(
                                        child: assetPath != null
                                            ? Image.asset(
                                                assetPath,
                                                fit: BoxFit.cover,
                                                errorBuilder: (context, error,
                                                        stackTrace) =>
                                                    avatarFallback(),
                                              )
                                            : (imageUrl != null &&
                                                    imageUrl.isNotEmpty)
                                                ? Image.network(
                                                    imageUrl,
                                                    fit: BoxFit.cover,
                                                    errorBuilder: (context,
                                                            error,
                                                            stackTrace) =>
                                                        avatarFallback(),
                                                  )
                                                : avatarFallback(),
                                      ),
                                    ),
                                    if (status.isNotEmpty)
                                      Positioned(
                                        bottom: 2,
                                        right: 2,
                                        child: Container(
                                          width: 14,
                                          height: 14,
                                          decoration: BoxDecoration(
                                            color: isOnline
                                                ? const Color(0xFF10B981)
                                                : const Color(0xFF3B82F6),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white,
                                              width: 2,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        name,
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w900,
                                          color: AppTheme.navyBlue,
                                        ),
                                      ),
                                      if (handle.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          handle,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.electricBlue,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                      if (academyName.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.stadium_rounded,
                                              size: 13,
                                              color: AppTheme.slateBlue,
                                            ),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: Text(
                                                academyName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  color: AppTheme.slateBlue,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                      if (rating.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.star_rounded,
                                              size: 15,
                                              color: Color(0xFFF59E0B),
                                            ),
                                            const SizedBox(width: 3),
                                            Text(
                                              rating,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                                color: AppTheme.navyBlue,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),

                            if (philosophy.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      philosophy,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        fontStyle: FontStyle.italic,
                                        color: Color(0xFF334155),
                                        height: 1.4,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    const Text(
                                      '— Coaching Philosophy',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF94A3B8),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            if (spec.isNotEmpty ||
                                exp.isNotEmpty ||
                                effectiveCertifications.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  if (spec.isNotEmpty)
                                    _buildPillTag(
                                      spec,
                                      const Color(0xFFEFF6FF),
                                      AppTheme.electricBlue,
                                    ),
                                  if (exp.isNotEmpty)
                                    _buildPillTag(
                                      exp,
                                      const Color(0xFFF1F5F9),
                                      const Color(0xFF475569),
                                    ),
                                  for (final cert in effectiveCertifications)
                                    _buildPillTag(
                                      cert,
                                      const Color(0xFFFEF3C7),
                                      const Color(0xFFB45309),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),

                      if (hasAboutCard) ...[
                        const SizedBox(height: 14),
                        _buildContainer(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.person_pin_rounded,
                                    color: AppTheme.electricBlue,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'About $name',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.navyBlue,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (bio.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  bio,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppTheme.navyBlue,
                                    height: 1.45,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                              if (philosophy.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  philosophy,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppTheme.slateBlue,
                                    height: 1.4,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                              if (effectiveSpecializations.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                const Text(
                                  'BIOMECHANICAL SPECIALIZATIONS',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.slateBlue,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: effectiveSpecializations
                                      .map(_buildSpecChip)
                                      .toList(),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],

                      if (sessionRows.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        _buildContainer(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.menu_book_rounded,
                                    color: AppTheme.electricBlue,
                                    size: 18,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'About the Sessions',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.navyBlue,
                                    ),
                                  ),
                                  SizedBox(width: 4),
                                  Text('📖', style: TextStyle(fontSize: 13.5)),
                                ],
                              ),
                              const SizedBox(height: 10),
                              for (int i = 0; i < sessionRows.length; i++) ...[
                                if (i > 0)
                                  const Divider(
                                    height: 18,
                                    color: AppTheme.cardBorderColor,
                                  ),
                                _buildSessionMetaRow(
                                  sessionRows[i].icon,
                                  sessionRows[i].label,
                                  sessionRows[i].value,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],

                      if (feePackages.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        _buildContainer(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.payments_rounded,
                                    color: Color(0xFF10B981),
                                    size: 18,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Fee & Packages',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.navyBlue,
                                    ),
                                  ),
                                  SizedBox(width: 4),
                                  Text('💸', style: TextStyle(fontSize: 13.5)),
                                ],
                              ),
                              const SizedBox(height: 10),
                              for (int i = 0; i < feePackages.length; i++) ...[
                                if (i > 0) const SizedBox(height: 10),
                                _buildFeePackageCard(feePackages[i]),
                              ],
                            ],
                          ),
                        ),
                      ],

                      if (awards.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        _buildContainer(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.school_rounded,
                                    color: Color(0xFFF59E0B),
                                    size: 18,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Awards & Recognitions',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.navyBlue,
                                    ),
                                  ),
                                  SizedBox(width: 4),
                                  Text('🎓', style: TextStyle(fontSize: 13.5)),
                                ],
                              ),
                              const SizedBox(height: 10),
                              for (int i = 0; i < awards.length; i++)
                                Padding(
                                  padding: EdgeInsets.only(
                                    bottom: i == awards.length - 1 ? 0 : 6,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        '• ',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.electricBlue,
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          awards[i],
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w500,
                                            color: AppTheme.navyBlue,
                                            height: 1.3,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 18),

                      // ── Ask Coach Action Card ──
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFFE2E8F0),
                            width: 1.1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: AppTheme.iceBlue,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.forum_outlined,
                                    size: 16,
                                    color: AppTheme.electricBlue,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Get Technique Advice from $name',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                      color: AppTheme.navyBlue,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Send a video clip or ask a technical doubt about batting shots, bowling mechanics, or footwork.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF64748B),
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 14),
                            // Submit Drill for Formal Review
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                icon: const Icon(
                                  Icons.videocam_outlined,
                                  size: 16,
                                  color: AppTheme.electricBlue,
                                ),
                                label: const Text(
                                  'SUBMIT DRILL VIDEO FOR REVIEW',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.electricBlue,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(
                                    color: Color(0xFFBFDBFE),
                                    width: 1.1,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 11),
                                  backgroundColor: const Color(0xFFF0F7FF),
                                ),
                                onPressed: () {
                                  AskCoachScreen.open(
                                    context,
                                    initialCoach: _coach,
                                    hideCoachSelector: true,
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Helper Widgets ────────────────────────────────────────────────────────
  Widget _buildContainer({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildPillTag(String label, Color bg, Color text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: text,
        ),
      ),
    );
  }

  Widget _buildSpecChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.iceBlue,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.lightBlue),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: AppTheme.electricBlue,
        ),
      ),
    );
  }

  Widget _buildSessionMetaRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: AppTheme.electricBlue),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.slateBlue,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.navyBlue,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFeePackageCard(Map<String, dynamic> pkg) {
    final String title = (pkg['title'] ?? '').toString().trim();
    final String tag = (pkg['tag'] ?? '').toString().trim();
    final String price = (pkg['price'] ?? '').toString().trim();
    final bool isHighlighted = pkg['isHighlighted'] == true;
    final List<String> features = _stringList(pkg['features']);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isHighlighted ? AppTheme.iceBlue : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isHighlighted
              ? AppTheme.electricBlue
              : AppTheme.cardBorderColor,
          width: isHighlighted ? 1.4 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.navyBlue,
                  ),
                ),
              ),
              if (tag.isNotEmpty) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: isHighlighted
                        ? AppTheme.electricBlue
                        : AppTheme.slateBlue,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    tag,
                    style: const TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (price.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              price,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isHighlighted
                    ? AppTheme.electricBlue
                    : AppTheme.navyBlue,
              ),
            ),
          ],
          if (features.isNotEmpty) ...[
            const SizedBox(height: 6),
            for (final feature in features)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.check_circle_rounded,
                        size: 11,
                        color: isHighlighted
                            ? AppTheme.electricBlue
                            : const Color(0xFF10B981),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        feature,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.slateBlue,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
