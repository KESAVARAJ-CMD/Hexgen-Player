import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/hexgen_colors.dart';
import '../../core/widgets/hexgen_badge.dart';
import '../../core/widgets/hexgen_card.dart';
import '../../services/demo_state.dart';
import 'coach_chat_screen.dart';

class CoachFeedbackScreen extends StatefulWidget {
  final Map<String, dynamic>? review;

  const CoachFeedbackScreen({super.key, this.review});

  @override
  State<CoachFeedbackScreen> createState() => _CoachFeedbackScreenState();
}

class _CoachFeedbackScreenState extends State<CoachFeedbackScreen> {
  final DemoState _state = DemoState();
  AudioPlayer? _audioPlayer;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;
  StreamSubscription<void>? _completeSub;
  bool _isPlayingAudio = false;
  bool _isLoadingAudio = false;
  String? _activeAudioUrl;
  String? _audioError;
  Duration _audioPosition = Duration.zero;
  Duration _audioDuration = Duration.zero;

  @override
  void initState() {
    super.initState();
    _state.addListener(_onStateChanged);
    try {
      final player = AudioPlayer();
      _audioPlayer = player;
      _positionSub = player.onPositionChanged.listen((pos) {
        if (mounted) setState(() => _audioPosition = pos);
      });
      _durationSub = player.onDurationChanged.listen((dur) {
        if (mounted) setState(() => _audioDuration = dur);
      });
      _completeSub = player.onPlayerComplete.listen((_) {
        if (mounted) {
          setState(() {
            _isPlayingAudio = false;
            _audioPosition = Duration.zero;
          });
        }
      });
    } catch (_) {
      // Headless / test environments without audio platform plugins.
    }
  }

  @override
  void dispose() {
    _state.removeListener(_onStateChanged);
    _positionSub?.cancel();
    _durationSub?.cancel();
    _completeSub?.cancel();
    try {
      _audioPlayer?.dispose();
    } catch (_) {}
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _toggleAudioPlayback(String url) async {
    final player = _audioPlayer;
    if (player == null || url.trim().isEmpty) return;
    try {
      setState(() => _audioError = null);
      if (_isPlayingAudio) {
        await player.pause();
        if (mounted) setState(() => _isPlayingAudio = false);
      } else {
        setState(() => _isLoadingAudio = true);
        if (_activeAudioUrl != url || _audioPosition == Duration.zero) {
          await player.play(UrlSource(url));
          _activeAudioUrl = url;
        } else {
          await player.resume();
        }
        if (mounted) {
          setState(() {
            _isLoadingAudio = false;
            _isPlayingAudio = true;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingAudio = false;
          _isPlayingAudio = false;
          _audioError = 'Unable to play voice memo right now.';
        });
      }
    }
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final fallback = _state.published ?? _state.draft ?? {};
    final rev = widget.review;
    final Map<String, String> f = rev != null
        ? {
            'strength': (rev['strength'] ?? fallback['strength'] ?? '').toString(),
            'focus': (rev['focus'] ?? fallback['focus'] ?? '').toString(),
            'note': (rev['notes'] ?? rev['note'] ?? fallback['note'] ?? '').toString(),
            'drill': (rev['drill'] ?? fallback['drill'] ?? '').toString(),
          }
        : fallback;
    final String coachName = (rev?['coachName'] ?? _state.activeCoachName).toString().trim();
    final String displayCoachName = coachName.isNotEmpty ? coachName : 'Coach';
    final String coachHandle = (rev?['coachHandle'] ?? _state.activeCoachHandle).toString().trim();
    final String strengthText = (f['strength'] ?? '').trim();
    final String focusText = (f['focus'] ?? '').trim();
    final String notesText = (f['note'] ?? '').trim();
    final String drillText = (f['drill'] ?? '').trim();
    final String audioUrl =
        (rev?['audioUrl'] ?? rev?['audio_url'] ?? fallback['audioUrl'] ?? '')
            .toString()
            .trim();
    final dynamic rawAudioDur = rev?['audioDurationSeconds'] ??
        rev?['audio_duration_seconds'] ??
        fallback['audioDurationSeconds'];
    final int audioDurationSeconds = rawAudioDur is num
        ? rawAudioDur.toInt()
        : (int.tryParse(rawAudioDur?.toString() ?? '') ?? 0);
    final String snapFrameUrl = (rev?['snapFrameUrl'] ??
            rev?['snap_frame_url'] ??
            fallback['snapFrameUrl'] ??
            '')
        .toString()
        .trim();
    final String referenceImageUrl = (rev?['referenceImageUrl'] ??
            rev?['reference_image_url'] ??
            fallback['referenceImageUrl'] ??
            '')
        .toString()
        .trim();
    final bool hasAnyMedia = audioUrl.isNotEmpty ||
        snapFrameUrl.isNotEmpty ||
        referenceImageUrl.isNotEmpty;

    return Scaffold(
      backgroundColor: AppTheme.iceBlue,
      appBar: AppBar(
        backgroundColor: AppTheme.iceBlue,
        elevation: 0,
        title: const Text(
          'Coach Feedback Report',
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
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
          children: [
            // Executive Summary Card
            _buildExecutiveSummaryCard(f, displayCoachName, coachHandle),

            if (audioUrl.isNotEmpty) ...[
              const SizedBox(height: 20),
              _sectionLabel('COACH VOICE MEMO'),
              const SizedBox(height: 10),
              _buildAudioMemoCard(audioUrl, audioDurationSeconds),
            ],

            if (snapFrameUrl.isNotEmpty || referenceImageUrl.isNotEmpty) ...[
              const SizedBox(height: 20),
              _sectionLabel('VISUAL EVIDENCE & COMPARISON'),
              const SizedBox(height: 10),
              _buildVisualComparisonSection(snapFrameUrl, referenceImageUrl),
            ],

            if (notesText.isNotEmpty) ...[
              const SizedBox(height: 20),
              _sectionLabel('TECHNICAL OBSERVATIONS'),
              const SizedBox(height: 10),
              _buildFormattedNotesList(notesText),
            ],

            if (drillText.isNotEmpty) ...[
              const SizedBox(height: 24),
              _buildDrillBanner(drillText),
            ],

            if (strengthText.isNotEmpty ||
                focusText.isNotEmpty ||
                notesText.isNotEmpty ||
                drillText.isNotEmpty ||
                hasAnyMedia) ...[
              const SizedBox(height: 24),
              // Discuss in WhatsApp-style DM
              GestureDetector(
                onTap: () {
                  final coach = _state.verifiedCoaches.firstWhere(
                    (c) => c['name'] == displayCoachName || (coachHandle.isNotEmpty && c['handle'] == coachHandle),
                    orElse: () => _state.verifiedCoaches.isNotEmpty
                        ? _state.verifiedCoaches.first
                        : <String, dynamic>{
                            'name': displayCoachName,
                            'handle': coachHandle,
                          },
                  );
                  CoachChatScreen.open(
                    context,
                    coach: coach,
                    initialAttachedSession: strengthText.isNotEmpty
                        ? 'Technical Feedback • $strengthText'
                        : 'Technical Feedback',
                  );
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryCtaGradient,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0052FF).withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.chat_bubble_rounded, size: 16, color: Colors.white),
                      SizedBox(width: 8),
                      Text(
                        'DISCUSS WITH COACH IN DM 💬',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildExecutiveSummaryCard(Map<String, String> f, String coachName, String coachHandle) {
    final activeCoach = _state.verifiedCoaches.firstWhere(
      (c) => c['name'] == coachName || (coachHandle.isNotEmpty && c['handle'] == coachHandle),
      orElse: () => <String, dynamic>{},
    );
    final assetPath = activeCoach['assetImage'] as String?;
    final imageUrl = activeCoach['image'] as String?;
    final cleanInitial = coachName.replaceAll(RegExp(r'^coach\s+', caseSensitive: false), '').trim();
    final initial = cleanInitial.isNotEmpty
        ? cleanInitial[0].toUpperCase()
        : (coachName.trim().isNotEmpty ? coachName.trim()[0].toUpperCase() : 'C');
    final strength = (f['strength'] ?? '').trim();
    final focus = (f['focus'] ?? '').trim();

    Widget fallbackAvatar() => Container(
          color: AppTheme.electricBlue,
          alignment: Alignment.center,
          child: Text(
            initial,
            style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
          ),
        );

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
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFD6E4F8), width: 1.5),
                ),
                child: ClipOval(
                  child: assetPath != null
                      ? Image.asset(
                          assetPath,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => fallbackAvatar(),
                        )
                      : (imageUrl != null && imageUrl.isNotEmpty)
                          ? Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => fallbackAvatar(),
                            )
                          : fallbackAvatar(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(coachName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppTheme.navyBlue)),
                    if (coachHandle.isNotEmpty)
                      Text(coachHandle, style: const TextStyle(fontSize: 11, color: AppTheme.slateBlue)),
                  ],
                ),
              ),
              const HexgenBadge(
                label: 'VERIFIED',
                variant: HexgenBadgeVariant.volt,
                fontSize: 8.5,
              ),
            ],
          ),
          if (strength.isNotEmpty || focus.isNotEmpty) ...[
            const SizedBox(height: 20),
            if (strength.isNotEmpty)
              _feedbackBlock('YOUR STRENGTH', strength, Icons.check_circle_outline_rounded, HexgenColors.voltGreen),
            if (strength.isNotEmpty && focus.isNotEmpty)
              const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Divider(height: 1, color: AppTheme.cardBorderColor)),
            if (focus.isNotEmpty)
              _feedbackBlock('YOUR NEXT FOCUS', focus, Icons.track_changes_rounded, AppTheme.electricBlue),
          ] else ...[
            const SizedBox(height: 16),
            const Text(
              'No published coach feedback yet.',
              style: TextStyle(fontSize: 12.5, color: AppTheme.slateBlue, fontWeight: FontWeight.w600),
            ),
          ],
        ],
      ),
    );
  }

  Widget _feedbackBlock(String label, String val, IconData icon, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(color: color.withAlpha(15), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: color, letterSpacing: 1.2)),
              const SizedBox(height: 4),
              Text(val, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppTheme.navyBlue, height: 1.4)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFormattedNotesList(String notes) {
    final lines = notes.split('\n').where((l) => l.trim().isNotEmpty).toList();
    if (lines.isEmpty) return const SizedBox.shrink();

    return Column(
      children: lines.map((line) {
        final cleanLine = line.replaceAll('•', '').trim();
        final parts = cleanLine.split(':');
        final String title = parts.length > 1 ? parts[0].replaceAll('Focus on', '').trim() : 'Observation';
        final String detail = parts.length > 1 ? parts.sublist(1).join(':').trim() : cleanLine;

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          child: HexgenCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: AppTheme.electricBlue.withAlpha(15), shape: BoxShape.circle),
                  child: const Icon(Icons.analytics_rounded, color: AppTheme.electricBlue, size: 14),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title.toUpperCase(), style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: AppTheme.electricBlue, letterSpacing: 0.8)),
                      const SizedBox(height: 2),
                      Text(detail, style: const TextStyle(fontSize: 12.5, color: AppTheme.navyBlue, height: 1.4)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDrillBanner(String drillTitle) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.pureWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: HexgenColors.voltGreen.withAlpha(100), width: 1.2),
        boxShadow: HexgenColors.cardShadow(),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('YOUR PRACTICE PLAN', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: HexgenColors.voltGreen, letterSpacing: 1.2)),
                const SizedBox(height: 6),
                Text(drillTitle, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: AppTheme.navyBlue)),
                const SizedBox(height: 2),
                const Text('A short, focused drill assigned by your coach.', style: TextStyle(fontSize: 11, color: AppTheme.slateBlue)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Icon(Icons.fitness_center_rounded, color: HexgenColors.voltGreen, size: 24),
        ],
      ),
    );
  }

  Widget _buildAudioMemoCard(String audioUrl, int fallbackDurationSeconds) {
    final totalDur = _audioDuration.inSeconds > 0
        ? _audioDuration
        : Duration(seconds: fallbackDurationSeconds);
    final maxMs = totalDur.inMilliseconds > 0
        ? totalDur.inMilliseconds.toDouble()
        : 1000.0;
    final posMs = _audioPosition.inMilliseconds
        .toDouble()
        .clamp(0.0, maxMs);

    return HexgenCard(
      hasGlow: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: _isLoadingAudio ? null : () => _toggleAudioPlayback(audioUrl),
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF059669), Color(0xFF10B981)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF10B981).withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: _isLoadingAudio
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          _isPlayingAudio
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _isPlayingAudio
                              ? 'PLAYING VOICE FEEDBACK'
                              : 'COACH AUDIO NOTE',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF047857),
                            letterSpacing: 0.5,
                          ),
                        ),
                        Text(
                          '${_formatDuration(_audioPosition)} / ${_formatDuration(totalDur)}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.navyBlue,
                          ),
                        ),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 3.5,
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                        overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                        activeTrackColor: const Color(0xFF059669),
                        inactiveTrackColor: const Color(0xFFBBF7D0),
                        thumbColor: const Color(0xFF059669),
                      ),
                      child: Slider(
                        value: posMs,
                        min: 0.0,
                        max: maxMs,
                        onChanged: (v) {
                          _audioPlayer?.seek(Duration(milliseconds: v.toInt()));
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_audioError != null) ...[
            const SizedBox(height: 6),
            Text(
              _audioError!,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFFDC2626),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVisualComparisonSection(
    String snapFrameUrl,
    String referenceImageUrl,
  ) {
    Widget imageTile(String label, String url, Color accent) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w900,
              color: accent,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: () {
              showDialog<void>(
                context: context,
                builder: (ctx) => Dialog(
                  backgroundColor: Colors.black,
                  insetPadding: const EdgeInsets.all(14),
                  child: Stack(
                    children: [
                      InteractiveViewer(
                        minScale: 1.0,
                        maxScale: 4.0,
                        child: Image.network(
                          url,
                          fit: BoxFit.contain,
                          errorBuilder: (c, e, s) => const Padding(
                            padding: EdgeInsets.all(32),
                            child: Icon(
                              Icons.broken_image_outlined,
                              color: Colors.white54,
                              size: 48,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: IconButton(
                          icon: const Icon(Icons.close_rounded, color: Colors.white),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                children: [
                  Image.network(
                    url,
                    height: 155,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        height: 155,
                        color: AppTheme.iceBlue,
                        alignment: Alignment.center,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.electricBlue,
                        ),
                      );
                    },
                    errorBuilder: (c, e, s) => Container(
                      height: 155,
                      color: AppTheme.iceBlue,
                      alignment: Alignment.center,
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.broken_image_outlined,
                            color: AppTheme.slateBlue,
                            size: 28,
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Image unavailable',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: AppTheme.slateBlue,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.zoom_in_rounded, color: Colors.white, size: 12),
                          SizedBox(width: 3),
                          Text(
                            'TAP TO ZOOM',
                            style: TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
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
        ],
      );
    }

    return HexgenCard(
      hasGlow: true,
      padding: const EdgeInsets.all(16),
      child: (snapFrameUrl.isNotEmpty && referenceImageUrl.isNotEmpty)
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: imageTile(
                    'YOUR SNAPPED FRAME',
                    snapFrameUrl,
                    const Color(0xFF059669),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: imageTile(
                    'PRO REFERENCE',
                    referenceImageUrl,
                    AppTheme.electricBlue,
                  ),
                ),
              ],
            )
          : (snapFrameUrl.isNotEmpty
              ? imageTile(
                  'YOUR SNAPPED FRAME',
                  snapFrameUrl,
                  const Color(0xFF059669),
                )
              : imageTile(
                  'PRO REFERENCE',
                  referenceImageUrl,
                  AppTheme.electricBlue,
                )),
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
