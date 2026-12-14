import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/services/coach_review_api_service.dart';

enum ReviewStatus { idle, pending, published }

class ReviewSubmissionResult {
  final bool syncedToBackend;
  final String? error;

  const ReviewSubmissionResult({
    required this.syncedToBackend,
    this.error,
  });
}

class DemoState extends ChangeNotifier {
  static final DemoState _instance = DemoState._internal();
  factory DemoState() => _instance;
  DemoState._internal();

  final CoachReviewApiService _apiService = CoachReviewApiService();

  String playerName = 'Player';
  String coachId = '';
  String activeCoachName = '';
  String activeCoachHandle = '';

  int allowance = 0;
  int activeCloudPlayerId = 0;
  bool isSyncing = false;
  bool isLiveCoachesConnected = false;
  bool isLiveReviewsConnected = false;
  String? lastSyncError;
  DateTime? _lastSyncAt;
  ReviewStatus status = ReviewStatus.idle;

  Map<String, String>? draft;
  Map<String, String>? published;

  final List<Map<String, dynamic>> verifiedCoaches = [];
  final List<Map<String, dynamic>> allReviews = [];

  List<Map<String, String>> get assignedCustomDrills {
    return allReviews
        .where(
          (r) =>
              r['status'] == 'PUBLISHED' &&
              (r['drill']?.toString().trim().isNotEmpty ?? false),
        )
        .map(
          (r) => {
            'title': r['drill'].toString().trim(),
            'reps': (r['session']?.toString().trim().isNotEmpty ?? false)
                ? r['session'].toString().trim()
                : 'Coach Drill',
            'coach': (r['coachName']?.toString().trim().isNotEmpty ?? false)
                ? r['coachName'].toString().trim()
                : 'Coach',
          },
        )
        .toList();
  }

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  bool _isUuid(String? id) => id != null && _uuidPattern.hasMatch(id.trim());

  Future<void> syncWithBackend({bool force = false}) async {
    if (isSyncing) return;
    if (!force &&
        _lastSyncAt != null &&
        DateTime.now().difference(_lastSyncAt!) < const Duration(seconds: 5)) {
      return;
    }

    isSyncing = true;
    lastSyncError = null;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final savedName = prefs.getString('player_name');
      if (savedName != null && savedName.trim().isNotEmpty) {
        playerName = savedName.trim();
      }
      activeCloudPlayerId = prefs.getInt('cloud_player_id') ?? 0;

      // 1. Fetch Coach list: GET /api/v1/player/coaches
      final coachesRes = await _apiService.fetchCoaches();
      if (coachesRes.success && coachesRes.data != null) {
        _mergeBackendCoaches(coachesRes.data!);
        isLiveCoachesConnected = true;
      } else {
        isLiveCoachesConnected = false;
        if (coachesRes.error != null) {
          lastSyncError = coachesRes.error;
        }
      }

      // 2. Fetch Player review requests & feedback if cloud_player_id is available
      if (activeCloudPlayerId > 0) {
        final reviewsRes =
            await _apiService.fetchPlayerReviewRequests(activeCloudPlayerId);
        if (reviewsRes.success && reviewsRes.data != null) {
          _applyBackendReviews(reviewsRes.data!);
          isLiveReviewsConnected = true;
          lastSyncError = null;
        } else {
          isLiveReviewsConnected = false;
          if (reviewsRes.error != null) {
            lastSyncError = reviewsRes.error;
          }
        }
      } else {
        isLiveReviewsConnected = false;
        allReviews.clear();
        published = null;
        activeCoachName = '';
        activeCoachHandle = '';
        status = ReviewStatus.idle;
      }

      _lastSyncAt = DateTime.now();
    } catch (e) {
      debugPrint('[DemoState] syncWithBackend error: $e');
      lastSyncError = e.toString();
    } finally {
      isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> clearForPlayerSwitch() async {
    isLiveReviewsConnected = false;
    _lastSyncAt = null;
    final prefs = await SharedPreferences.getInstance();
    activeCloudPlayerId = prefs.getInt('cloud_player_id') ?? 0;
    final savedName = prefs.getString('player_name');
    if (savedName != null && savedName.trim().isNotEmpty) {
      playerName = savedName.trim();
    }
    allReviews.clear();
    published = null;
    activeCoachName = '';
    activeCoachHandle = '';
    status = ReviewStatus.idle;
    notifyListeners();
    await syncWithBackend(force: true);
  }

  String _firstNonEmpty(List<dynamic> candidates, [String fallback = '']) {
    for (final c in candidates) {
      if (c != null) {
        final s = c.toString().trim();
        if (s.isNotEmpty) return s;
      }
    }
    return fallback;
  }

  List<String> _stringList(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  String _stringOrJoinedList(List<dynamic> candidates) {
    for (final c in candidates) {
      if (c == null) continue;
      if (c is List) {
        final joined = c
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .join(', ');
        if (joined.isNotEmpty) return joined;
      } else {
        final s = c.toString().trim();
        if (s.isNotEmpty) return s;
      }
    }
    return '';
  }

  List<Map<String, dynamic>> _parseFeePackages(dynamic raw) {
    if (raw is! List) return const [];
    final packages = <Map<String, dynamic>>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final title = (item['title'] ?? item['name'] ?? '').toString().trim();
      final price = (item['price'] ?? item['amount'] ?? '').toString().trim();
      if (title.isEmpty && price.isEmpty) continue;
      packages.add({
        'title': title,
        'tag': (item['tag'] ?? '').toString().trim(),
        'price': price,
        'features': _stringList(item['features']),
        'isHighlighted':
            (item['is_highlighted'] ?? item['isHighlighted']) == true,
      });
    }
    return packages;
  }

  Map<String, dynamic> mapBackendCoach(Map<String, dynamic> raw) {
    final id = (raw['id'] ?? raw['coach_id'] ?? '').toString().trim();
    final name = _firstNonEmpty([
      raw['display_name'],
      raw['name'],
      raw['full_name'],
      raw['coach_name'],
    ]);
    final rawHandle = _firstNonEmpty([
      raw['coach_code'],
      raw['handle'],
      raw['username'],
    ]);
    final handle = rawHandle.isEmpty
        ? ''
        : (rawHandle.startsWith('@') ? rawHandle : '@$rawHandle');

    final role = _firstNonEmpty([
      raw['specialization'],
      raw['role'],
      raw['specialty'],
    ]);

    final expVal =
        raw['experience_years'] ?? raw['experience'] ?? raw['years_experience'];
    String experience = '';
    if (expVal is num) {
      if (expVal > 0) {
        experience = '${expVal.toInt()} Yrs Coaching';
      }
    } else if (expVal != null) {
      final expStr = expVal.toString().trim();
      if (expStr.isNotEmpty) {
        experience = expStr.contains('Yr') ? expStr : '$expStr Yrs Coaching';
      }
    }

    final spec = _firstNonEmpty([raw['spec'], raw['specialization'], role]);

    final rawStatus = raw['status']?.toString().trim().toUpperCase() ?? '';
    final bool isOnline =
        (raw['is_online'] == true) || (rawStatus == 'ONLINE NOW');
    final String statusText = isOnline
        ? 'ONLINE NOW'
        : (rawStatus.isNotEmpty ? rawStatus : '');

    final rawRating = raw['average_rating'] ?? raw['rating'];
    final num? numericRating = rawRating is num
        ? rawRating
        : num.tryParse(rawRating?.toString() ?? '');
    final String ratingLabel = (numericRating != null && numericRating > 0)
        ? '★ ${numericRating.toStringAsFixed(1)}'
        : '';

    final imageUrl = _firstNonEmpty([
      raw['profile_image_url'],
      raw['avatar_url'],
      raw['image_url'],
    ]);
    final coverPhotoUrl =
        _firstNonEmpty([raw['cover_photo_url'], raw['coverPhotoUrl']]);
    final bioText = _firstNonEmpty([raw['bio']]);
    final coachingPhilosophy = _firstNonEmpty(
        [raw['coaching_philosophy'], raw['coachingPhilosophy']]);
    final certification = _firstNonEmpty([raw['certification']]);
    final responseTime = _firstNonEmpty([raw['response_time']]);

    final academyName =
        _firstNonEmpty([raw['academy_name'], raw['academyName']]);
    final specializations = _stringList(raw['specializations']);
    final certifications = _stringList(raw['certifications']);
    final availability = _stringOrJoinedList([raw['availability']]);
    final targetAthletes =
        _stringOrJoinedList([raw['target_athletes'], raw['targetAthletes']]);
    final sessionFormats =
        _stringOrJoinedList([raw['session_formats'], raw['sessionFormats']]);
    final coachingLocations = _stringOrJoinedList(
        [raw['coaching_locations'], raw['coachingLocations']]);
    final feePackages =
        _parseFeePackages(raw['fee_packages'] ?? raw['feePackages']);
    final awards = _stringList(raw['awards']);

    String pricing = _firstNonEmpty([
      raw['pricing'],
      raw['session_price'],
      raw['fee'],
    ]);
    if (pricing.isEmpty && feePackages.isNotEmpty) {
      final highlighted = feePackages.firstWhere(
        (p) => p['isHighlighted'] == true,
        orElse: () => feePackages.first,
      );
      pricing = (highlighted['price'] ?? '').toString().trim();
    }

    return {
      'id': id,
      'name': name,
      'handle': handle,
      'role': role,
      'rating': ratingLabel,
      'status': statusText,
      'statusColor':
          isOnline ? const Color(0xFF00E676) : const Color(0xFF3B82F6),
      'experience': experience,
      'image': imageUrl.isNotEmpty ? imageUrl : null,
      'coverPhotoUrl': coverPhotoUrl.isNotEmpty ? coverPhotoUrl : null,
      'assetImage': null,
      'spec': spec,
      'bio': bioText,
      'coachingPhilosophy': coachingPhilosophy,
      'certification': certification,
      'academyName': academyName,
      'specializations': specializations,
      'certifications': certifications,
      'availability': availability,
      'targetAthletes': targetAthletes,
      'sessionFormats': sessionFormats,
      'coachingLocations': coachingLocations,
      'feePackages': feePackages,
      'awards': awards,
      'responseTime': responseTime,
      'pricing': pricing,
    };
  }

  void _mergeBackendCoaches(List<Map<String, dynamic>> remoteCoaches) {
    final List<Map<String, dynamic>> mapped =
        remoteCoaches.map(mapBackendCoach).toList();

    verifiedCoaches
      ..clear()
      ..addAll(mapped);
  }

  void _applyBackendReviews(List<Map<String, dynamic>> remoteItems) {
    final List<Map<String, dynamic>> mapped =
        remoteItems.map(_mapBackendReview).toList();
    allReviews
      ..clear()
      ..addAll(mapped);

    final latestPublished = mapped.firstWhere(
      (r) => r['status'] == 'PUBLISHED',
      orElse: () => <String, dynamic>{},
    );
    if (latestPublished.isNotEmpty) {
      activeCoachName = (latestPublished['coachName'] ?? '').toString();
      activeCoachHandle = (latestPublished['coachHandle'] ?? '').toString();
      published = {
        'strength': (latestPublished['strength'] ?? '').toString(),
        'focus': (latestPublished['focus'] ?? '').toString(),
        'note': (latestPublished['note'] ?? '').toString(),
        'drill': (latestPublished['drill'] ?? '').toString(),
        if ((latestPublished['audioUrl'] ?? '').toString().isNotEmpty)
          'audioUrl': latestPublished['audioUrl'].toString(),
        if (latestPublished['audioDurationSeconds'] != null)
          'audioDurationSeconds':
              latestPublished['audioDurationSeconds'].toString(),
        if ((latestPublished['snapFrameUrl'] ?? '').toString().isNotEmpty)
          'snapFrameUrl': latestPublished['snapFrameUrl'].toString(),
        if ((latestPublished['referenceImageUrl'] ?? '').toString().isNotEmpty)
          'referenceImageUrl': latestPublished['referenceImageUrl'].toString(),
      };
      status = ReviewStatus.published;
    } else if (mapped.any((r) => r['status'] == 'PENDING')) {
      published = null;
      status = ReviewStatus.pending;
    } else {
      published = null;
      activeCoachName = '';
      activeCoachHandle = '';
      status = ReviewStatus.idle;
    }
  }

  Map<String, dynamic> _mapBackendReview(Map<String, dynamic> raw) {
    final cId = (raw['coach_id'] ?? '').toString();
    final matchedCoach = verifiedCoaches.firstWhere(
      (c) => (c['id']?.toString() ?? '') == cId,
      orElse: () => <String, dynamic>{},
    );

    final cName = _firstNonEmpty(
      [raw['coach_name'], raw['coachName'], matchedCoach['name']],
      'Coach',
    );
    final cHandle = _firstNonEmpty([
      raw['coach_handle'],
      raw['coachHandle'],
      raw['coach_code'],
      matchedCoach['handle'],
    ]);

    final rawStatus = (raw['status'] ?? 'pending').toString().toLowerCase();
    final normalizedStatus = rawStatus == 'published' ? 'PUBLISHED' : 'PENDING';

    final sessionId = raw['session_id'];
    final overNum = raw['over_number'];
    final ballNum = raw['ball_number'];
    final sessionParts = <String>[];
    if (sessionId != null) sessionParts.add('SESSION #$sessionId');
    if (overNum != null) sessionParts.add('OVER $overNum');
    if (ballNum != null) sessionParts.add('BALL $ballNum');
    final sessionLabel = sessionParts.isNotEmpty
        ? sessionParts.join(' • ')
        : ((raw['topic'] ?? '').toString().trim().toUpperCase());

    final rawDate = (raw['reviewed_at'] ?? raw['created_at'] ?? '').toString();
    final formattedDate = _formatIsoDate(rawDate);

    final strength = (raw['strength'] ?? '').toString().trim();
    final focus = (raw['focus'] ?? '').toString().trim();
    final notes = (raw['notes'] ?? raw['note'] ?? '').toString().trim();
    final drill = (raw['drill'] ?? '').toString().trim();
    final videoPath = raw['video_path']?.toString().trim();
    final audioUrl = (raw['audio_url'] ?? '').toString().trim();
    final rawAudioDuration = raw['audio_duration_seconds'];
    final int? audioDurationSeconds = rawAudioDuration is num
        ? rawAudioDuration.toInt()
        : int.tryParse(rawAudioDuration?.toString() ?? '');
    final snapFrameUrl = (raw['snap_frame_url'] ?? '').toString().trim();
    final referenceImageUrl =
        (raw['reference_image_url'] ?? '').toString().trim();

    return {
      'id': raw['id']?.toString(),
      'playerId': raw['player_id'],
      if (raw['player_name'] != null) 'playerName': raw['player_name'].toString(),
      'coachId': cId,
      'coachName': cName,
      'coachHandle': cHandle,
      'coachImage': matchedCoach['image'],
      'coachAssetImage': matchedCoach['assetImage'],
      'date': formattedDate,
      'session': sessionLabel,
      'sessionId': sessionId,
      'overNumber': overNum,
      'ballNumber': ballNum,
      if (videoPath != null && videoPath.isNotEmpty) 'videoPath': videoPath,
      'status': normalizedStatus,
      'topic': (raw['topic'] ?? '').toString().trim(),
      'question': (raw['question'] ?? '').toString().trim(),
      'strength': strength,
      'focus': focus,
      'note': notes,
      'drill': drill,
      if (audioUrl.isNotEmpty) 'audioUrl': audioUrl,
      if (audioDurationSeconds != null && audioDurationSeconds > 0)
        'audioDurationSeconds': audioDurationSeconds,
      if (snapFrameUrl.isNotEmpty) 'snapFrameUrl': snapFrameUrl,
      if (referenceImageUrl.isNotEmpty)
        'referenceImageUrl': referenceImageUrl,
      'isRemote': true,
    };
  }

  String _formatIsoDate(String iso) {
    if (iso.trim().isEmpty) return '';
    final parsed = DateTime.tryParse(iso)?.toLocal();
    if (parsed == null) return iso;
    const months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC'
    ];
    final now = DateTime.now();
    final isToday =
        parsed.year == now.year && parsed.month == now.month && parsed.day == now.day;
    final datePart =
        '${parsed.day.toString().padLeft(2, '0')} ${months[parsed.month - 1]} ${parsed.year}';
    return isToday ? 'TODAY • $datePart' : datePart;
  }

  void publishFeedback({
    required String strength,
    required String focus,
    required String note,
    required String drill,
  }) {
    published = {
      'strength': strength,
      'focus': focus,
      'note': note,
      'drill': drill,
    };
    status = ReviewStatus.published;
    notifyListeners();
  }

  Future<ReviewSubmissionResult> submitQuestionAsync({
    String? coachId,
    required String coachName,
    required String coachHandle,
    required String topic,
    required String question,
    required String session,
    int? sessionId,
    int? overNumber,
    int? ballNumber,
    String? videoPath,
  }) async {
    activeCoachName = coachName;
    activeCoachHandle = coachHandle;

    final prefs = await SharedPreferences.getInstance();
    activeCloudPlayerId = prefs.getInt('cloud_player_id') ?? 0;

    final resolvedCoach = verifiedCoaches.firstWhere(
      (c) =>
          (coachId != null && c['id']?.toString() == coachId) ||
          c['name'] == coachName ||
          (coachHandle.isNotEmpty && c['handle'] == coachHandle),
      orElse: () => <String, dynamic>{},
    );
    final effectiveCoachId = (coachId != null && coachId.trim().isNotEmpty)
        ? coachId.trim()
        : (resolvedCoach['id']?.toString() ?? '');
    final effectiveQuestion = question.trim().isNotEmpty ? question.trim() : topic;

    if (activeCloudPlayerId > 0 && _isUuid(effectiveCoachId)) {
      final res = await _apiService.createReviewRequest(
        playerId: activeCloudPlayerId,
        coachId: effectiveCoachId,
        topic: topic,
        question: effectiveQuestion,
        sessionId: sessionId,
        overNumber: overNumber,
        ballNumber: ballNumber,
        videoPath: videoPath,
      );

      if (res.success) {
        if (res.data != null && res.data!.isNotEmpty) {
          allReviews.insert(0, _mapBackendReview(res.data!));
        }
        status = ReviewStatus.pending;
        notifyListeners();
        await syncWithBackend(force: true);
        return const ReviewSubmissionResult(syncedToBackend: true);
      } else {
        return ReviewSubmissionResult(
          syncedToBackend: false,
          error: res.error,
        );
      }
    }

    final reason = activeCloudPlayerId <= 0
        ? 'No cloud_player_id selected'
        : 'Coach UUID not available from backend';

    return ReviewSubmissionResult(
      syncedToBackend: false,
      error: reason,
    );
  }

  void submitQuestion({
    required String coachName,
    required String coachHandle,
    required String topic,
    required String question,
    required String session,
  }) {
    activeCoachName = coachName;
    activeCoachHandle = coachHandle;
    notifyListeners();
  }

  Future<void> load() async {
    await syncWithBackend();
  }

  Future<void> save() async {
    notifyListeners();
  }

  void submitReview(
    String notes, {
    required String targetCoach,
    required String targetCoachHandle,
  }) {
    status = ReviewStatus.pending;
    activeCoachName = targetCoach;
    activeCoachHandle = targetCoachHandle;
    notifyListeners();
  }

  void reset() {
    status = ReviewStatus.idle;
    draft = null;
    published = null;
    notifyListeners();
  }
}
