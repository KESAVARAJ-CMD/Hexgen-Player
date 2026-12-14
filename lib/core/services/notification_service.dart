import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../network/api_constants.dart';
import 'coach_review_api_service.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final ValueNotifier<List<Map<String, dynamic>>> notificationsNotifier =
      ValueNotifier<List<Map<String, dynamic>>>([]);

  WebSocket? _webSocket;
  Timer? _reconnectTimer;
  Timer? _pollTimer;
  bool _isConnecting = false;
  int _wsFailCount = 0;

  /// Initialize service: fetch via GET API, periodic polling & establish WebSocket connection
  Future<void> init({int playerId = 1}) async {
    await fetchNotifications(playerId: playerId);
    _startPeriodicPolling(playerId: playerId);
    connectWebSocket();
  }

  void _startPeriodicPolling({int playerId = 1}) {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      fetchNotifications(playerId: playerId);
    });
  }

  /// Helper to extract the exact note/message typed by Admin
  static String extractExactAdminNote(Map<String, dynamic> raw) {
    final noteCandidates = [
      raw['message'],
      raw['admin_note'],
      raw['adminNote'],
      raw['note'],
      raw['body'],
      raw['content'],
      raw['reason'],
      raw['rejection_reason'],
      raw['rejectionReason'],
      raw['missing_info_note'],
      raw['missingInfoNote'],
      raw['description'],
      raw['text'],
    ];

    for (final candidate in noteCandidates) {
      if (candidate != null) {
        final str = candidate.toString().trim();
        if (str.isNotEmpty && str != 'null') {
          return str;
        }
      }
    }
    return '';
  }

  /// Fetch notifications from backend API, active coaches & player review notifications
  Future<List<Map<String, dynamic>>> fetchNotifications({int playerId = 1}) async {
    final List<Map<String, dynamic>> allNotifications = [];
    final Set<String> activeCoachNames = {};

    // 1. Fetch active coaches from GET /api/v1/player/coaches
    try {
      final coachesRes = await CoachReviewApiService().fetchCoaches();
      if (coachesRes.success && coachesRes.data != null) {
        for (final coach in coachesRes.data!) {
          final name = (coach['name'] ?? coach['display_name'] ?? '').toString().trim();
          final status = (coach['status'] ?? '').toString().toUpperCase();
          final exactNote = extractExactAdminNote(coach);

          if (name.isNotEmpty) {
            if (status == 'DISABLED' || status == 'REJECTED' || status == 'REMOVED') {
              final noteMsg = exactNote.isNotEmpty
                  ? exactNote
                  : 'Coach $name is no longer available. Your session reviews & data remain safely saved.';
              allNotifications.add({
                'id': 'coach_dis_${coach['id'] ?? name}',
                'title': 'Coach $name Removed by Admin 🚫',
                'message': noteMsg,
                'type': 'coach_removed',
                'created_at': coach['updatedAt'] ?? coach['createdAt'] ?? DateTime.now().toIso8601String(),
              });
            } else {
              activeCoachNames.add(name.toLowerCase());
            }
          }
        }
      }
    } catch (e) {
      debugPrint('[NotificationService] fetchCoaches error: $e');
    }

    // 2. Fetch direct notifications endpoints if backend provides them
    final notificationEndpoints = [
      ApiConstants.notifications,
      '${ApiConstants.baseUrl}/v1/notifications',
      '${ApiConstants.baseUrl}/notifications',
    ];

    for (final url in notificationEndpoints) {
      try {
        final response = await http
            .get(
              Uri.parse(url),
              headers: {
                'Accept': 'application/json',
                'Content-Type': 'application/json',
              },
            )
            .timeout(const Duration(seconds: 3));

        if (response.statusCode == 200) {
          final decoded = jsonDecode(response.body);
          final List<dynamic> rawList = decoded is List
              ? decoded
              : (decoded is Map && decoded['items'] is List)
                  ? decoded['items']
                  : (decoded is Map && decoded['notifications'] is List)
                      ? decoded['notifications']
                      : [];

          for (final rawItem in rawList.whereType<Map>()) {
            final itemMap = Map<String, dynamic>.from(rawItem);
            final exactNote = extractExactAdminNote(itemMap);
            itemMap['message'] = exactNote.isNotEmpty ? exactNote : (itemMap['message'] ?? '');
            allNotifications.add(itemMap);
          }
          break; // Stop if successfully retrieved
        }
      } catch (e) {
        debugPrint('[NotificationService] GET notification endpoint ($url): $e');
      }
    }

    // 3. Fetch Review Requests & Coach Feedback for active player
    final Set<String> removedCoachesFromReviews = {};
    try {
      final reviewRes = await CoachReviewApiService().fetchPlayerReviewRequests(playerId);
      if (reviewRes.success && reviewRes.data != null) {
        for (final item in reviewRes.data!) {
          final status = (item['status'] ?? '').toString().toLowerCase();
          final coachName = item['coach_name'] ?? 'Coach';
          final topic = item['topic'] ?? 'Review Request';
          final createdAt = item['created_at'] ?? '';
          final reviewedAt = item['reviewed_at'] ?? createdAt;

          // Detect if review is associated with a coach no longer in active coaches (e.g. Coach kesav)
          if (coachName.toString().isNotEmpty &&
              !activeCoachNames.contains(coachName.toString().toLowerCase())) {
            removedCoachesFromReviews.add(coachName.toString());
          }

          if (status == 'published' || status == 'completed') {
            final focusText = item['focus']?.toString().trim();
            final notesText = item['notes']?.toString().trim();
            final detailMessage = (focusText != null && focusText.isNotEmpty)
                ? 'Focus: $focusText'
                : (notesText != null && notesText.isNotEmpty)
                    ? notesText.split('\n').first
                    : 'Tap to view review report & drills.';

            allNotifications.add({
              'id': 'rev_${item['id']}',
              'title': 'Coach $coachName published review 🎯',
              'message': 'Topic: $topic • $detailMessage',
              'type': 'review_published',
              'created_at': reviewedAt,
            });
          } else if (status == 'pending') {
            final question = item['question']?.toString().trim() ?? topic;
            allNotifications.add({
              'id': 'rev_${item['id']}',
              'title': 'Review request sent to Coach $coachName ⏳',
              'message': 'Question: "$question"',
              'type': 'review_pending',
              'created_at': createdAt,
            });
          }
        }
      }
    } catch (e) {
      debugPrint('[NotificationService] fetchPlayerReviewRequests error: $e');
    }

    // 4. Add Coach Removal Notifications for inactive coaches (e.g. Coach kesav)
    for (final coachName in removedCoachesFromReviews) {
      allNotifications.add({
        'id': 'coach_rem_${coachName.toLowerCase()}',
        'title': 'Coach $coachName Removed by Admin 🚫',
        'message': 'Coach $coachName is no longer available. Your past session reviews and reports remain safely saved.',
        'type': 'coach_removed',
        'created_at': DateTime.now().toIso8601String(),
      });
    }

    // Deduplicate notifications by ID or title+message
    final Map<String, Map<String, dynamic>> dedupedMap = {};
    for (final item in allNotifications) {
      final key = item['id'] ?? '${item['title']}_${item['message']}';
      dedupedMap[key] = item;
    }
    final dedupedList = dedupedMap.values.toList();

    // Sort notifications by timestamp descending (newest first)
    dedupedList.sort((a, b) {
      final tA = a['created_at']?.toString() ?? '';
      final tB = b['created_at']?.toString() ?? '';
      return tB.compareTo(tA);
    });

    notificationsNotifier.value = dedupedList;
    return dedupedList;
  }

  /// 5. WebSocket (/api/v1/notifications/ws) for real-time notification push
  void connectWebSocket() async {
    if (_isConnecting || _webSocket != null) return;
    if (_wsFailCount > 3) return; // Fall back to HTTP polling if WS is restricted (HTTP 403)
    _isConnecting = true;

    try {
      final wsUrl = ApiConstants.notificationsWsUrl;
      _webSocket = await WebSocket.connect(
        wsUrl,
        headers: {
          if (ApiConstants.reviewDemoKey.trim().isNotEmpty)
            'X-Review-Demo-Key': ApiConstants.reviewDemoKey.trim(),
        },
      ).timeout(const Duration(seconds: 6));

      _isConnecting = false;
      _wsFailCount = 0;

      debugPrint('[NotificationService] WebSocket connected successfully');
      _webSocket!.listen(
        (data) {
          try {
            final decoded = jsonDecode(data.toString());
            if (decoded is Map) {
              final rawData = decoded['data'] is Map
                  ? Map<String, dynamic>.from(decoded['data'])
                  : Map<String, dynamic>.from(decoded);

              final eventType = (decoded['event'] ?? decoded['type'] ?? rawData['type'] ?? rawData['event'] ?? '').toString().toLowerCase();
              final coachName = rawData['coach_name'] ?? rawData['coachName'] ?? rawData['name'] ?? 'Coach';
              final exactAdminNote = extractExactAdminNote(rawData);

              String title = (rawData['title'] ?? rawData['subject'] ?? '').toString().trim();
              String message = exactAdminNote;

              if (eventType.contains('coach') || eventType.contains('remove') || eventType.contains('disable')) {
                if (title.isEmpty) {
                  title = 'Coach $coachName Removed by Admin 🚫';
                }
                if (message.isEmpty) {
                  message = 'Coach $coachName is no longer available. Your past session data remains safely saved.';
                }
              }

              final notification = <String, dynamic>{
                'id': rawData['id'] ?? 'ws_${DateTime.now().millisecondsSinceEpoch}',
                'title': title.isNotEmpty ? title : 'Notification',
                'message': message,
                'type': eventType.isNotEmpty ? eventType : 'coach_removed',
                'created_at': rawData['created_at'] ?? rawData['createdAt'] ?? DateTime.now().toIso8601String(),
                'note': exactAdminNote,
              };

              final currentList = List<Map<String, dynamic>>.from(notificationsNotifier.value);
              currentList.insert(0, notification);
              notificationsNotifier.value = currentList;
              debugPrint('[NotificationService] Real-time notification received: ${notification['title']} - $message');
            }
          } catch (e) {
            debugPrint('[NotificationService] WS message parse error: $e');
          }
        },
        onError: (error) {
          _scheduleReconnect();
        },
        onDone: () {
          _scheduleReconnect();
        },
      );
    } catch (e) {
      _isConnecting = false;
      _wsFailCount++;
      if (_wsFailCount <= 1) {
        debugPrint('[NotificationService] WebSocket connection standby (HTTP Polling Active)');
      }
      _scheduleReconnect();
    }
  }

  void _scheduleReconnect() {
    _webSocket = null;
    _reconnectTimer?.cancel();
    if (_wsFailCount <= 3) {
      _reconnectTimer = Timer(const Duration(seconds: 30), () {
        connectWebSocket();
      });
    }
  }

  void dispose() {
    _pollTimer?.cancel();
    _reconnectTimer?.cancel();
    _webSocket?.close();
    _webSocket = null;
  }
}
