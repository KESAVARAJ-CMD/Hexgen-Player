import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../network/api_constants.dart';
import '../network/matrix_api_service.dart';

class SessionItem {
  final String id;
  final String title;
  final String name;
  final String date;
  final String time;
  final String lane;
  final String coach;
  final String oversCount;
  final String speed;
  final String armType;
  final String bowlerType;
  final String length;
  final String variation;
  final String direction;
  final String level;
  final bool isUpcoming;
  final List<Map<String, dynamic>> overs;
  final String sessionToken;
  final int intervalBetweenBalls;
  final int intervalBetweenOvers;

  /// Standardized 17-character unique Session ID (e.g. HEX-2026-9F8A1B7C)
  static String generateSessionId() {
    final random = Random();
    final p1 = random.nextInt(0x10000).toRadixString(16).padLeft(4, '0').toUpperCase();
    final p2 = random.nextInt(0x10000).toRadixString(16).padLeft(4, '0').toUpperCase();
    return 'HEX-2026-$p1$p2';
  }

  SessionItem({
    required this.id,
    required this.title,
    required this.name,
    required this.date,
    required this.time,
    this.lane = 'Hexgen Turf',
    this.coach = 'Self Practice',
    required this.oversCount,
    required this.speed,
    this.armType = 'Right Arm',
    this.bowlerType = 'Pace',
    this.length = 'Good Length',
    this.variation = 'Swing',
    this.direction = 'In',
    this.level = 'Basic',
    this.isUpcoming = false,
    required this.overs,
    String? sessionToken,
    this.intervalBetweenBalls = 5,
    this.intervalBetweenOvers = 10,
  }) : sessionToken = sessionToken ?? generateSessionId();

  Map<String, dynamic> toJson() => {
    'id': id,
    'sessionId': sessionToken,
    'sessionToken': sessionToken,
    'title': title,
    'name': name,
    'date': date,
    'time': time,
    'lane': lane,
    'coach': coach,
    'oversCount': oversCount,
    'speed': speed,
    'armType': armType,
    'bowlerType': bowlerType,
    'length': length,
    'variation': variation,
    'direction': direction,
    'level': level,
    'isUpcoming': isUpcoming,
    'overs': overs,
    'intervalBetweenBalls': intervalBetweenBalls,
    'intervalBetweenOvers': intervalBetweenOvers,
  };

  factory SessionItem.fromJson(Map<String, dynamic> json) => SessionItem(
    id: json['id'] as String? ?? 'SES-01',
    sessionToken: (json['sessionId'] ?? json['sessionToken']) as String?,
    title: json['title'] as String? ?? 'Session',
    name: json['name'] as String? ?? 'Practice Session',
    date: json['date'] as String? ?? '',
    time: json['time'] as String? ?? '',
    lane: json['lane'] as String? ?? 'Hexgen Turf',
    coach: json['coach'] as String? ?? 'Self Practice',
    oversCount: json['oversCount'] as String? ?? '6 Overs',
    speed: json['speed'] as String? ?? '140 km/h',
    armType: json['armType'] as String? ?? 'Right Arm',
    bowlerType: json['bowlerType'] as String? ?? 'Pace',
    length: json['length'] as String? ?? 'Good Length',
    variation: json['variation'] as String? ?? 'Swing',
    direction: json['direction'] as String? ?? 'In',
    level: json['level'] as String? ?? 'Basic',
    isUpcoming: json['isUpcoming'] as bool? ?? false,
    overs: (json['overs'] as List<dynamic>?)
            ?.map((e) => Map<String, dynamic>.from(e as Map))
            .toList() ??
        [],
    intervalBetweenBalls: (json['intervalBetweenBalls'] as num?)?.toInt() ??
        (json['interval_between_balls'] as num?)?.toInt() ??
        5,
    intervalBetweenOvers: (json['intervalBetweenOvers'] as num?)?.toInt() ??
        (json['interval_between_overs'] as num?)?.toInt() ??
        10,
  );

  SessionItem copyWith({
    String? id,
    String? sessionToken,
    String? title,
    String? name,
    String? date,
    String? time,
    String? lane,
    String? coach,
    String? oversCount,
    String? speed,
    String? armType,
    String? bowlerType,
    String? length,
    String? variation,
    String? direction,
    String? level,
    bool? isUpcoming,
    List<Map<String, dynamic>>? overs,
    int? intervalBetweenBalls,
    int? intervalBetweenOvers,
  }) {
    return SessionItem(
      id: id ?? this.id,
      sessionToken: sessionToken ?? this.sessionToken,
      title: title ?? this.title,
      name: name ?? this.name,
      date: date ?? this.date,
      time: time ?? this.time,
      lane: lane ?? this.lane,
      coach: coach ?? this.coach,
      oversCount: oversCount ?? this.oversCount,
      speed: speed ?? this.speed,
      armType: armType ?? this.armType,
      bowlerType: bowlerType ?? this.bowlerType,
      length: length ?? this.length,
      variation: variation ?? this.variation,
      direction: direction ?? this.direction,
      level: level ?? this.level,
      isUpcoming: isUpcoming ?? this.isUpcoming,
      overs: overs ?? this.overs,
      intervalBetweenBalls: intervalBetweenBalls ?? this.intervalBetweenBalls,
      intervalBetweenOvers: intervalBetweenOvers ?? this.intervalBetweenOvers,
    );
  }

  Map<String, dynamic> toMap() => toJson();
}

class SessionsService extends ChangeNotifier {
  static final SessionsService _instance = SessionsService._internal();
  factory SessionsService() => _instance;
  SessionsService._internal() {
    _loadFromPrefs();
  }

  static const String _legacyPrefKey = 'hexgen_user_sessions_v1';
  String _activePlayerPrefKey = 'hexgen_user_sessions_default_v2';
  final List<SessionItem> _sessions = [];

  List<SessionItem> get sessions => List.unmodifiable(_sessions);

  /// Sessions that are scheduled/upcoming (with QR ready to scan on machine)
  List<SessionItem> get upcomingSessions =>
      _sessions.where((s) => s.isUpcoming).toList();

  /// Sessions that have been played (history with video and overs)
  List<SessionItem> get pastSessions =>
      _sessions.where((s) => !s.isUpcoming).toList();

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Clean legacy shared key that had cross-player contamination
      await prefs.remove(_legacyPrefKey);

      final pIdStr = prefs.getString('player_id');
      int numericPlayerId = int.tryParse(pIdStr?.replaceAll(RegExp(r'\D'), '') ?? '') ?? 0;
      if (numericPlayerId <= 0) {
        numericPlayerId = prefs.getInt('cloud_player_id') ?? 0;
      }

      if (numericPlayerId > 0) {
        _activePlayerPrefKey = 'hexgen_user_sessions_p${numericPlayerId}_v2';
        final jsonList = prefs.getStringList(_activePlayerPrefKey);
        if (jsonList != null && jsonList.isNotEmpty) {
          _sessions.clear();
          for (final str in jsonList) {
            try {
              final item = SessionItem.fromJson(jsonDecode(str) as Map<String, dynamic>);
              _sessions.add(item);
            } catch (_) {}
          }
        }
      }
    } catch (_) {}
    notifyListeners();
    // Fetch live recorded sessions from cloud backend
    fetchCloudSessions();
  }

  Future<SessionItem> addSession(SessionItem item) async {
    SessionItem sessionToSave = item;

    // Call Cloud POST /api/v1/sessions/create (with offline fallback)
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawName = prefs.getString('player_name') ??
          prefs.getString('user_name') ??
          '';
      final playerName = rawName.trim().isNotEmpty
          ? rawName.trim()
          : (item.name.trim().isNotEmpty ? item.name.trim() : 'Player');

      final rawMobile = prefs.getString('player_phone') ??
          prefs.getString('user_phone') ??
          prefs.getString('mobile_number') ??
          '';
      final playerMobile = rawMobile.trim().length >= 5
          ? rawMobile.trim()
          : '9876543210';

      final rawPlayerId = prefs.getString('player_id') ?? '';
      final playerId = rawPlayerId.trim().isNotEmpty ? rawPlayerId.trim() : 'USR-101';

      final apiOvers = _buildApiOvers(item);

      final sessionMap = {
        'name': item.name,
        'sessionName': item.name,
        'session_name': item.name,
        'oversCount': apiOvers.isNotEmpty ? apiOvers.length : 1,
        'numOvers': apiOvers.isNotEmpty ? apiOvers.length : 1,
        'intervalBetweenBalls': item.intervalBetweenBalls,
        'interval_between_balls': item.intervalBetweenBalls,
        'intervalBalls': item.intervalBetweenBalls,
        'interval_balls': item.intervalBetweenBalls,
        'delayBetweenBalls': item.intervalBetweenBalls,
        'delay_between_balls': item.intervalBetweenBalls,
        'ballInterval': item.intervalBetweenBalls,
        'ball_interval': item.intervalBetweenBalls,
        'intervalBetweenOvers': item.intervalBetweenOvers,
        'interval_between_overs': item.intervalBetweenOvers,
        'intervalOvers': item.intervalBetweenOvers,
        'interval_overs': item.intervalBetweenOvers,
        'delayBetweenOvers': item.intervalBetweenOvers,
        'delay_between_overs': item.intervalBetweenOvers,
      };

      final requestBody = {
        'player_id': playerId,
        'player_name': playerName,
        'mobile_number': playerMobile,
        'session_name': item.name,
        'num_overs': apiOvers.isNotEmpty ? apiOvers.length : 1,
        'intervalBetweenBalls': item.intervalBetweenBalls,
        'interval_between_balls': item.intervalBetweenBalls,
        'intervalBalls': item.intervalBetweenBalls,
        'interval_balls': item.intervalBetweenBalls,
        'delayBetweenBalls': item.intervalBetweenBalls,
        'delay_between_balls': item.intervalBetweenBalls,
        'ballInterval': item.intervalBetweenBalls,
        'ball_interval': item.intervalBetweenBalls,
        'intervalBetweenOvers': item.intervalBetweenOvers,
        'interval_between_overs': item.intervalBetweenOvers,
        'intervalOvers': item.intervalBetweenOvers,
        'interval_overs': item.intervalBetweenOvers,
        'delayBetweenOvers': item.intervalBetweenOvers,
        'delay_between_overs': item.intervalBetweenOvers,
        'sessionId': item.sessionToken,
        'sessionToken': item.sessionToken,
        'session_id': item.sessionToken,
        'player': {
          'name': playerName,
          'mobile': playerMobile,
          'batsmanType': item.armType,
        },
        'session': sessionMap,
        'sessionInfo': sessionMap,
        'session_info': sessionMap,
        'overs': apiOvers.isNotEmpty ? apiOvers : item.overs,
      };

      debugPrint(
        '[SessionsService] POST ${ApiConstants.createSession} -> '
        'intervalBetweenBalls=${item.intervalBetweenBalls}, '
        'intervalBetweenOvers=${item.intervalBetweenOvers}',
      );

      final response = await http.post(
        Uri.parse(ApiConstants.createSession),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      ).timeout(const Duration(seconds: 8));

      debugPrint(
        '[SessionsService] createSession status=${response.statusCode} body=${response.body}',
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final cloudSessionId = data['sessionId'] ?? data['sessionToken'] ?? data['session_id'];
        if (cloudSessionId != null && cloudSessionId is String && cloudSessionId.isNotEmpty) {
          sessionToSave = item.copyWith(sessionToken: cloudSessionId);
        }
      }
    } catch (e) {
      debugPrint('[SessionsService] createSession error: $e');
      // Offline fallback: retains the generated 17-char sessionToken
    }

    // Insert at the beginning so the newest session appears at the top
    _sessions.insert(0, sessionToSave);
    notifyListeners();
    await _saveToPrefs();
    return sessionToSave;
  }

  List<Map<String, dynamic>> _buildApiOvers(SessionItem item) {
    final List<Map<String, dynamic>> apiOvers = [];
    for (int i = 0; i < item.overs.length; i++) {
      final over = item.overs[i];
      final rawSpeed = double.tryParse(over['speed'].toString().replaceAll(RegExp(r'[^0-9.]'), ''))?.round() ?? 90;
      final bowlerRaw = (over['bowlerType'] ?? over['session_bowler_type'] ?? item.bowlerType).toString();
      final armRaw = (over['armType'] ?? over['session_arm_type'] ?? item.armType).toString();
      final lenRaw = (over['length'] ?? over['session_length'] ?? item.length).toString();
      final varRaw = (over['variation'] ?? over['session_variation'] ?? item.variation).toString();
      final dirRaw = (over['direction'] ?? item.direction).toString();
      final lvlRaw = (over['level'] ?? over['spin_level'] ?? over['spinLevel'] ?? item.level).toString();
      final lineNo = int.tryParse((over['lineNo'] ?? over['session_line'] ?? '3').toString()) ?? 3;

      final upperBowler = bowlerRaw.toUpperCase();
      final upperVar = varRaw.toUpperCase();
      String normBowler = 'PACE';
      if (upperBowler.contains('OFF') || upperVar.contains('OFF')) {
        normBowler = 'OFFSPIN';
      } else if (upperBowler.contains('LEG') || upperVar.contains('LEG')) {
        normBowler = 'LEGSPIN';
      } else if (upperBowler.contains('WRIST')) {
        normBowler = 'WRIST';
      } else if (upperBowler.contains('SPIN')) {
        normBowler = upperVar.contains('LEG') ? 'LEGSPIN' : 'OFFSPIN';
      }

      String normVar = 'SWING';
      if (normBowler == 'PACE') {
        if (upperVar.contains('STRAIGHT') || upperVar == 'NONE' || upperVar.isEmpty) {
          normVar = 'NONE';
        } else if (upperVar.contains('SEAM')) {
          normVar = 'SEAM';
        } else {
          normVar = 'SWING';
        }
      } else {
        if (upperVar.contains('OFF')) {
          normVar = 'OFFSPIN';
        } else if (upperVar.contains('LEG')) {
          normVar = 'LEGSPIN';
        } else {
          normVar = 'NONE';
        }
      }

      final normArm = armRaw.toUpperCase().contains('LEFT') ? 'LEFT' : 'RIGHT';
      String normLen = 'GOOD';
      final upperLen = lenRaw.toUpperCase();
      if (upperLen.contains('SLOT')) {
        normLen = 'SLOT';
      } else if (upperLen.contains('FULL')) {
        normLen = 'FULL';
      } else if (upperLen.contains('SHORT')) {
        normLen = 'SHORT';
      }

      final normDirection = dirRaw.toUpperCase().contains('IN') ? 'IN' : 'OUT';

      final upperLvl = lvlRaw.toUpperCase();
      String normSpinLevel = 'BASIC';
      if (upperLvl.contains('HIGH') || upperLvl.contains('ADV')) {
        normSpinLevel = 'HIGH';
      } else if (upperLvl.contains('MED')) {
        normSpinLevel = 'MEDIUM';
      }

      final bool drift = over['drift'] == true;
      final bool randomSpinSwing = over['randomSpin'] == true || over['randomSpinSwing'] == true;
      final bool randomLineLength = over['randomLength'] == true || over['randomLineLength'] == true;
      final bool randomSpeed = over['randomSpeed'] == true;

      apiOvers.add({
        'over_number': i + 1,
        'overNumber': i + 1,
        'speed': rawSpeed,
        'bowler_type': normBowler,
        'bowlerType': normBowler,
        'arm_type': normArm,
        'armType': normArm,
        'length': normLen,
        'line_no': lineNo,
        'lineNo': lineNo,
        'variation': normVar,
        'direction': normDirection,
        'spin_level': normSpinLevel,
        'spinLevel': normSpinLevel,
        'drift': drift,
        'random_spin_swing': randomSpinSwing,
        'randomSpinSwing': randomSpinSwing,
        'random_line_length': randomLineLength,
        'randomLineLength': randomLineLength,
        'random_speed': randomSpeed,
        'randomSpeed': randomSpeed,
        'intervalBetweenBalls': item.intervalBetweenBalls,
        'interval_between_balls': item.intervalBetweenBalls,
        'delayBetweenBalls': item.intervalBetweenBalls,
        'intervalBetweenOvers': item.intervalBetweenOvers,
        'interval_between_overs': item.intervalBetweenOvers,
        'delayBetweenOvers': item.intervalBetweenOvers,
      });
    }
    return apiOvers;
  }

  /// Updates an upcoming session in Cloud Neon DB via PUT /api/v1/sessions/{sessionId}
  /// and saves locally. Returns the updated SessionItem, or null if rejected because already completed.
  Future<SessionItem?> updateSession(SessionItem updatedItem) async {
    SessionItem sessionToSave = updatedItem;

    if (updatedItem.isUpcoming && updatedItem.sessionToken.isNotEmpty) {
      try {
        final apiOvers = _buildApiOvers(updatedItem);
        final numOvers = apiOvers.isNotEmpty ? apiOvers.length : 1;

        final requestBody = {
          'session_name': updatedItem.name,
          'num_overs': numOvers,
          'intervalBetweenBalls': updatedItem.intervalBetweenBalls,
          'interval_between_balls': updatedItem.intervalBetweenBalls,
          'intervalBetweenOvers': updatedItem.intervalBetweenOvers,
          'interval_between_overs': updatedItem.intervalBetweenOvers,
          'overs': apiOvers.isNotEmpty ? apiOvers : updatedItem.overs,
          'session': {
            'name': updatedItem.name,
            'oversCount': numOvers,
            'numOvers': numOvers,
            'intervalBetweenBalls': updatedItem.intervalBetweenBalls,
            'intervalBetweenOvers': updatedItem.intervalBetweenOvers,
          },
        };

        final url = ApiConstants.updateSession(updatedItem.sessionToken);
        debugPrint('[SessionsService] PUT $url -> name=${updatedItem.name}, overs=$numOvers');

        final res = await http
            .put(
              Uri.parse(url),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(requestBody),
            )
            .timeout(const Duration(seconds: 8));

        debugPrint('[SessionsService] updateSession status=${res.statusCode} body=${res.body}');

        if (res.statusCode == 400 || res.statusCode == 403 || res.statusCode == 409) {
          // Already played / COMPLETED on cloud — cannot edit
          await markAsPlayed(updatedItem.id);
          return null;
        }

        if (res.statusCode == 200) {
          try {
            final data = jsonDecode(res.body);
            final cloudSessionId = data['sessionId'] ?? data['sessionToken'] ?? data['session_id'];
            if (cloudSessionId != null && cloudSessionId is String && cloudSessionId.isNotEmpty) {
              sessionToSave = updatedItem.copyWith(sessionToken: cloudSessionId);
            }
          } catch (_) {}
        }
      } catch (e) {
        debugPrint('[SessionsService] updateSession error: $e');
        // Offline / fallback: still update locally
      }
    }

    final idx = _sessions.indexWhere((s) => s.id == sessionToSave.id);
    if (idx != -1) {
      _sessions[idx] = sessionToSave;
      notifyListeners();
      await _saveToPrefs();
    }
    return sessionToSave;
  }

  /// Switch to a new player, immediately wipe old player's past sessions, and fetch new player's cloud sessions
  Future<void> clearAndFetchForPlayer({
    String? mobileNumber,
    String? playerId,
    int? numericPlayerId,
  }) async {
    // Keep only local upcoming sessions, clear past sessions of previous player
    _sessions.removeWhere((s) => !s.isUpcoming);
    notifyListeners();

    await fetchCloudSessions(
      mobileNumber: mobileNumber,
      playerId: playerId ?? (numericPlayerId != null && numericPlayerId > 0 ? 'HX-${numericPlayerId.toString().padLeft(4, '0')}' : null),
    );
  }

  /// Fetch live recorded sessions & video replays from Hexgen Matrix Backend dynamically for the current player
  Future<void> fetchCloudSessions({String? mobileNumber, String? playerId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Remove old legacy shared key
      await prefs.remove(_legacyPrefKey);

      final phone = mobileNumber ?? prefs.getString('player_phone') ?? '';
      final pIdStr = playerId ?? prefs.getString('player_id');
      int numericPlayerId = int.tryParse(pIdStr?.replaceAll(RegExp(r'\D'), '') ?? '') ?? 0;
      if (numericPlayerId <= 0) {
        numericPlayerId = prefs.getInt('cloud_player_id') ?? 0;
      }

      // If we don't have a valid numericPlayerId, resolve it from registered players
      if (numericPlayerId <= 0 && phone.isNotEmpty) {
        final players = await MatrixApiService().fetchPlayersByMobile(phone);
        if (players.isNotEmpty) {
          final savedName = prefs.getString('player_name')?.trim().toLowerCase();
          final matched = players.firstWhere(
            (p) => p.playerName.trim().toLowerCase() == savedName,
            orElse: () => players.first,
          );
          numericPlayerId = matched.playerId;
        }
      }

      if (numericPlayerId <= 0) {
        return;
      }

      _activePlayerPrefKey = 'hexgen_user_sessions_p${numericPlayerId}_v2';

      bool loadedFromPlayerApi = false;
      final List<SessionItem> playerCloudSessions = [];

      // 1. PRIMARY API: GET /api/matrix/players/{player_id}/sessions
      final data = await MatrixApiService().fetchPlayerSessions(numericPlayerId);
      if (data != null && data['sessions'] is List) {
        final rawSessions = data['sessions'] as List<dynamic>;
        final playerName = data['player_name'] as String? ?? 'Player';

        final totalCount = rawSessions.length;
        for (int sessionIdx = 0; sessionIdx < rawSessions.length; sessionIdx++) {
          final s = rawSessions[sessionIdx];
          final sMap = s as Map<String, dynamic>;
          final sId = sMap['session_id'] as int? ?? (sessionIdx + 1);
          final sName = sMap['session_name'] as String? ?? 'Session $sId';
          final sessionSeqNum = totalCount - sessionIdx;
          final sessionTag = 'Session $sessionSeqNum';
          final displayDate = sMap['display_date'] as String? ?? '';
          final sessionDateRaw = sMap['session_date'] as String? ?? '';
          final int? cloudNumOvers = (sMap['num_overs'] as num?)?.toInt() ??
              (sMap['numOvers'] as num?)?.toInt() ??
              (sMap['overs_count'] as num?)?.toInt() ??
              (sMap['total_overs'] as num?)?.toInt();
          final location = sMap['location'] as String? ?? 'Hexgen Turf';
          final videosList = (sMap['videos'] as List<dynamic>?) ?? [];

          String dateStr = 'Recent';
          String timeStr = '12:00 PM';
          if (displayDate.contains('•')) {
            final parts = displayDate.split('•');
            dateStr = parts[0].trim();
            timeStr = parts[1].trim();
          } else if (sessionDateRaw.isNotEmpty) {
            try {
              final dt = DateTime.parse(sessionDateRaw).toLocal();
              const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
              dateStr = '${dt.day} ${months[dt.month - 1]} ${dt.year}';
              final h = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
              final ampm = dt.hour >= 12 ? 'PM' : 'AM';
              timeStr = '${h.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')} $ampm';
            } catch (_) {}
          }

          final rawOvers = (sMap['overs'] as List<dynamic>?) ?? [];
          final List<Map<String, dynamic>> parsedOvers = [];

          for (int i = 0; i < rawOvers.length; i++) {
            final o = rawOvers[i] as Map<String, dynamic>;
            final overNum = o['over_number'] as int? ?? (i + 1);
            final speedKmh = (o['speed_kmh'] as num?)?.toDouble() ?? 100.0;
            final bowlerType = o['bowler_type'] as String? ?? 'PACE';
            final variation = o['variation'] as String?;
            final styleDisplay = o['style_display'] as String? ?? (variation != null ? '$bowlerType • $variation' : bowlerType);

            // 1. Parse ball-by-ball videos directly from over's 'videos' list
            final Map<int, String> ballVideosMap = {};
            final overVideosRaw = (o['videos'] as List<dynamic>?) ?? [];
            for (final v in overVideosRaw) {
              if (v is Map) {
                final bNum = v['ball_number'] as int? ?? 1;
                final vPath = v['video_path'] as String?;
                if (vPath != null && vPath.isNotEmpty) {
                  ballVideosMap[bNum] = vPath;
                }
              }
            }

            // 2. Fallback: match from session-level videos array by over_number
            if (ballVideosMap.isEmpty && videosList.isNotEmpty) {
              for (final v in videosList) {
                if (v is Map) {
                  final vOverNum = v['over_number'] as int?;
                  if (vOverNum == overNum) {
                    final bNum = v['ball_number'] as int? ?? 1;
                    final vPath = v['video_path'] as String?;
                    if (vPath != null && vPath.isNotEmpty) {
                      ballVideosMap[bNum] = vPath;
                    }
                  }
                }
              }
            }

            final bool backendHasVideo = (o['has_video'] as bool?) ?? false;
            final bool hasOverVideo = (backendHasVideo || ballVideosMap.isNotEmpty) && ballVideosMap.isNotEmpty;
            final String? firstVideoPath = ballVideosMap.isNotEmpty ? ballVideosMap.values.first : null;
            final int rawBalls = (o['balls'] as num?)?.toInt() ?? 0;
            final int balls = rawBalls > 0 ? rawBalls : (hasOverVideo ? 6 : 0);

            // Skip unbowled placeholder over (0 balls & no video) if at least 1 over is already added
            if (balls == 0 && !hasOverVideo && parsedOvers.isNotEmpty && i > 0) {
              continue;
            }

            final displayBalls = balls > 0 ? balls : 6;
            parsedOvers.add({
              'over': 'Over ${overNum.toString().padLeft(2, '0')}',
              'summary': '$displayBalls Balls • ${speedKmh.toStringAsFixed(0)} km/h • $styleDisplay',
              'speed': '${speedKmh.toStringAsFixed(0)} km/h',
              'type': styleDisplay,
              'has_video': hasOverVideo,
              'video_path': firstVideoPath,
              'ball_videos': ballVideosMap,
              'bowler_type': bowlerType,
              'variation': variation,
            });
          }

          if (parsedOvers.isEmpty) {
            parsedOvers.add({
              'over': 'Over 01',
              'summary': '6 Balls • 120 km/h • Pace',
              'speed': '120 km/h',
              'type': 'Pace',
              'has_video': false,
              'video_path': null,
              'ball_videos': <int, String>{},
            });
          }

          // Prioritize cloud's num_overs if specified, so extra/unbowled overs in backend don't inflate the overs count
          final int realOversCount = (cloudNumOvers != null && cloudNumOvers > 0)
              ? cloudNumOvers
              : (parsedOvers.isNotEmpty ? parsedOvers.length : 1);

          // If backend returned more overs than the actual session booked/created overs, trim them
          if (realOversCount > 0 && parsedOvers.length > realOversCount) {
            parsedOvers.removeRange(realOversCount, parsedOvers.length);
          }

          final firstOver = parsedOvers.first;
          final cloudSessionId = 'SES-CLOUD-$sId';
          playerCloudSessions.add(
            SessionItem(
              id: cloudSessionId,
              title: sessionTag,
              name: sName,
              date: dateStr,
              time: timeStr,
              lane: location,
              coach: playerName,
              oversCount: '$realOversCount ${realOversCount == 1 ? "Over" : "Overs"}',
              speed: firstOver['speed'] as String? ?? '120 km/h',
              armType: 'Right Arm',
              bowlerType: firstOver['bowler_type'] as String? ?? 'Pace',
              length: 'Good',
              variation: firstOver['variation'] as String? ?? 'Swing',
              direction: 'In',
              level: 'Pro',
              isUpcoming: false,
              overs: parsedOvers,
            ),
          );
        }
        loadedFromPlayerApi = true;
      }

      // 2. FALLBACK to searchVideos if player API didn't return anything AND we need to search by playerId
      if (!loadedFromPlayerApi && phone.isNotEmpty) {
        final cloudVideos = await MatrixApiService().searchVideos(
          mobileNumber: phone,
          playerId: numericPlayerId,
        );
        if (cloudVideos.isNotEmpty) {
          final grouped = <int, List<MatrixVideoItem>>{};
          for (final v in cloudVideos) {
            if (v.playerId == numericPlayerId) {
              grouped.putIfAbsent(v.sessionId, () => []).add(v);
            }
          }

          const months = [
            'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
            'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
          ];

          final groupedList = grouped.entries.toList();
          for (int i = 0; i < groupedList.length; i++) {
            final entry = groupedList[i];
            final sessionId = entry.key;
            final ballsList = entry.value;
            final first = ballsList.first;
            final sName = first.sessionName.isNotEmpty ? first.sessionName : 'Session $sessionId';

            DateTime? parsedDate;
            try {
              parsedDate = DateTime.tryParse(first.sessionDate)?.toLocal();
            } catch (_) {}

            String dateStr = 'Today';
            String timeStr = '11:00 AM';
            if (parsedDate != null) {
              dateStr = '${parsedDate.day} ${months[parsedDate.month - 1]} ${parsedDate.year}';
              final hour = parsedDate.hour > 12
                  ? parsedDate.hour - 12
                  : (parsedDate.hour == 0 ? 12 : parsedDate.hour);
              final ampm = parsedDate.hour >= 12 ? 'PM' : 'AM';
              final minuteStr = parsedDate.minute.toString().padLeft(2, '0');
              timeStr = '${hour.toString().padLeft(2, '0')}:$minuteStr $ampm';
            }

            int calculatedOvers = (ballsList.length / 6).ceil();
            if (calculatedOvers < 1) calculatedOvers = 1;
            if (calculatedOvers > 10) calculatedOvers = 10;
            final totalOversCount = calculatedOvers;

            final List<Map<String, dynamic>> sessionOvers = [];

            for (int o = 0; o < totalOversCount; o++) {
              final overNum = o + 1;
              final overName = 'Over ${overNum.toString().padLeft(2, '0')}';

              String? videoPath;
              String uploadStatus = 'completed';
              String summary = '6 Balls • 140.0 km/h • Turf Delivery';
              String speed = '140.0 km/h';
              String type = 'Turf Delivery';

              if (o < ballsList.length) {
                final ball = ballsList[o];
                videoPath = ball.videoPath;
                uploadStatus = ball.uploadStatus;
                final mb = (ball.fileSizeBytes / (1024 * 1024)).toStringAsFixed(1);
                summary = 'Cloud Replay • $mb MB • $uploadStatus';
                speed = '142.0 km/h';
                type = 'Match Replay';
              }

              sessionOvers.add({
                'over': overName,
                'summary': summary,
                'speed': speed,
                'type': type,
                'has_video': videoPath != null,
                'video_path': videoPath,
                'upload_status': uploadStatus,
              });
            }

            final cloudSessionId = 'SES-CLOUD-$sessionId';
            final fallbackSeq = groupedList.length - i;
            playerCloudSessions.add(
              SessionItem(
                id: cloudSessionId,
                title: 'Session $fallbackSeq',
                name: sName,
                date: dateStr,
                time: timeStr,
                lane: 'Hexgen Turf',
                coach: first.playerName.isNotEmpty ? first.playerName : 'Self Practice',
                oversCount: '$totalOversCount ${totalOversCount == 1 ? "Over" : "Overs"}',
                speed: '142.0 km/h',
                armType: 'Right Arm',
                bowlerType: 'Pace',
                length: 'Good',
                variation: 'Swing',
                direction: 'In',
                level: 'Pro',
                isUpcoming: false,
                overs: sessionOvers,
              ),
            );
          }
        }
      }

      // Preserve local upcoming sessions for this player, replace past sessions with ONLY this player's cloud sessions
      final upcoming = _sessions.where((s) => s.isUpcoming).toList();

      // 3. SYNC BOOKED SESSIONS via GET /api/v1/sessions/user/{mobile_number}
      if (phone.isNotEmpty) {
        try {
          final digits = phone.replaceAll(RegExp(r'\D'), '');
          final last10 = digits.length > 10 ? digits.substring(digits.length - 10) : digits;
          if (last10.isNotEmpty) {
            final userRes = await http
                .get(
                  Uri.parse(ApiConstants.userSessions(last10)),
                  headers: {'Accept': 'application/json'},
                )
                .timeout(const Duration(seconds: 6));

            if (userRes.statusCode == 200) {
              final decoded = jsonDecode(userRes.body);
              final List<dynamic> rawBooked = [];
              if (decoded is List) {
                rawBooked.addAll(decoded);
              } else if (decoded is Map) {
                if (decoded['upcoming'] is List) rawBooked.addAll(decoded['upcoming']);
                if (decoded['sessions'] is List) rawBooked.addAll(decoded['sessions']);
              }

              for (final b in rawBooked) {
                if (b is! Map) continue;
                final bMap = Map<String, dynamic>.from(b);
                final token = (bMap['sessionId'] ?? bMap['sessionToken'] ?? bMap['session_id'] ?? '').toString();
                if (token.isEmpty) continue;

                final status = (bMap['status'] ?? bMap['sessionStatus'] ?? '').toString().toUpperCase();
                final isCompleted = status == 'COMPLETED' || status == 'CONSUMED';

                final localIdx = upcoming.indexWhere((u) => u.sessionToken == token);
                if (isCompleted) {
                  if (localIdx != -1) {
                    upcoming[localIdx] = upcoming[localIdx].copyWith(isUpcoming: false);
                  }
                } else if (localIdx == -1) {
                  // Booked session exists in cloud (e.g. booked from another device) and is READY_TO_BOWL
                  final rawOvers = (bMap['overs'] as List<dynamic>?) ?? (bMap['overs_config'] as List<dynamic>?) ?? [];
                  final numOvers = (bMap['num_overs'] as num?)?.toInt() ??
                      (bMap['numOvers'] as num?)?.toInt() ??
                      (rawOvers.isNotEmpty ? rawOvers.length : 1);
                  final sName = (bMap['session_name'] ?? bMap['sessionName'] ?? bMap['name'] ?? 'Practice').toString();

                  final List<Map<String, dynamic>> parsedBookedOvers = [];
                  for (int idx = 0; idx < rawOvers.length; idx++) {
                    final o = rawOvers[idx];
                    if (o is! Map) continue;
                    final oNum = (o['over_number'] ?? o['overNumber'] ?? (idx + 1));
                    final spd = (o['speed'] as num?)?.toDouble() ?? 70.0;
                    final bType = (o['bowler_type'] ?? o['bowlerType'] ?? 'PACE').toString();
                    final aType = (o['arm_type'] ?? o['armType'] ?? 'RIGHT').toString();
                    final len = (o['length'] ?? 'GOOD').toString();
                    final rawVari = (o['variation'] ?? 'SWING').toString();
                    final uVari = rawVari.toUpperCase();
                    final String displayVari = (uVari == 'NONE' || uVari.contains('STRAIGHT'))
                        ? 'Straight'
                        : (uVari.contains('SEAM')
                            ? 'Seam'
                            : (uVari.contains('OFF')
                                ? 'Off Spin'
                                : (uVari.contains('LEG')
                                    ? 'Leg Spin'
                                    : (uVari.contains('SWING') ? 'Swing' : rawVari))));
                    final dir = (o['direction'] ?? 'OUT').toString();
                    final sLvl = (o['spin_level'] ?? o['spinLevel'] ?? o['level'] ?? 'BASIC').toString();
                    final lineNo = (o['line_no'] ?? o['lineNo'] ?? 3);
                    final displayBowler = (bType.toUpperCase().contains('SPIN') || bType.toUpperCase().contains('WRIST'))
                        ? 'Spin'
                        : 'Pace';

                    parsedBookedOvers.add({
                      'over': 'Over ${oNum.toString().padLeft(2, '0')}',
                      'summary': '6 Balls • ${spd.toStringAsFixed(1)} km/h • $displayVari',
                      'speed': '${spd.toStringAsFixed(1)} km/h',
                      'type': '$displayBowler - $displayVari',
                      'armType': aType.toUpperCase().contains('LEFT') ? 'Left Arm' : 'Right Arm',
                      'bowlerType': displayBowler,
                      'length': len,
                      'variation': displayVari,
                      'direction': dir.toUpperCase().contains('IN') ? 'In' : 'Out',
                      'level': sLvl.toUpperCase().contains('HIGH')
                          ? 'High'
                          : (sLvl.toUpperCase().contains('MED') ? 'Medium' : 'Basic'),
                      'lineNo': lineNo,
                      'session_line': lineNo,
                    });
                  }

                  final firstSpd = parsedBookedOvers.isNotEmpty
                      ? (parsedBookedOvers.first['speed'] as String? ?? '70.0 km/h')
                      : '70.0 km/h';

                  upcoming.insert(
                    0,
                    SessionItem(
                      id: 'SES-BKD-$token',
                      sessionToken: token,
                      title: 'Session ${upcoming.length + 1}',
                      name: sName,
                      date: 'Booked',
                      time: 'Ready',
                      oversCount: '$numOvers ${numOvers == 1 ? "Over" : "Overs"}',
                      speed: firstSpd,
                      isUpcoming: true,
                      overs: parsedBookedOvers,
                      intervalBetweenBalls: (bMap['intervalBetweenBalls'] as num?)?.toInt() ??
                          (bMap['interval_between_balls'] as num?)?.toInt() ??
                          5,
                      intervalBetweenOvers: (bMap['intervalBetweenOvers'] as num?)?.toInt() ??
                          (bMap['interval_between_overs'] as num?)?.toInt() ??
                          10,
                    ),
                  );
                }
              }
            }
          }
        } catch (e) {
          debugPrint('[SessionsService] userSessions sync skipped: $e');
        }
      }

      _sessions.clear();
      _sessions.addAll(upcoming.where((s) => s.isUpcoming));
      _sessions.addAll(playerCloudSessions);

      notifyListeners();
      await _saveToPrefs();
    } catch (e) {
      debugPrint('[SessionsService] fetchCloudSessions error: $e');
    }
  }

  /// Deletes a session. If it is an Upcoming session, also calls DELETE /api/v1/sessions/{sessionId}
  /// on Cloud Neon DB. Returns false if cloud rejected deletion because session is already COMPLETED.
  Future<bool> deleteSession(String id) async {
    final idx = _sessions.indexWhere((s) => s.id == id);
    final target = idx != -1 ? _sessions[idx] : null;

    if (target != null && target.isUpcoming && target.sessionToken.isNotEmpty) {
      try {
        final url = ApiConstants.deleteSession(target.sessionToken);
        debugPrint('[SessionsService] DELETE $url');
        final res = await http.delete(Uri.parse(url)).timeout(const Duration(seconds: 8));
        debugPrint('[SessionsService] deleteSession status=${res.statusCode} body=${res.body}');

        if (res.statusCode == 400 || res.statusCode == 403 || res.statusCode == 409) {
          // Already played / COMPLETED on cloud — cannot delete; move to past locally
          await markAsPlayed(id);
          return false;
        }
      } catch (e) {
        debugPrint('[SessionsService] deleteSession cloud error: $e');
        // Offline fallback: proceed with local deletion
      }
    }

    _sessions.removeWhere((s) => s.id == id);
    notifyListeners();
    await _saveToPrefs();
    return true;
  }

  Future<bool> deleteSessionById(String id) => deleteSession(id);

  Future<void> markAsPlayed(String id) async {
    final idx = _sessions.indexWhere((s) => s.id == id);
    if (idx != -1) {
      _sessions[idx] = _sessions[idx].copyWith(isUpcoming: false);
      notifyListeners();
      await _saveToPrefs();
    }
  }

  Future<void> _saveToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stringList = _sessions.map((item) => jsonEncode(item.toJson())).toList();
      await prefs.setStringList(_activePlayerPrefKey, stringList);
    } catch (_) {}
  }
}
