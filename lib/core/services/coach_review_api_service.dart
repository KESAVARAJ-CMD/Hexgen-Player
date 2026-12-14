import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../network/api_constants.dart';

class CoachReviewApiResult<T> {
  final bool success;
  final int? statusCode;
  final T? data;
  final String? error;

  const CoachReviewApiResult({
    required this.success,
    this.statusCode,
    this.data,
    this.error,
  });
}

class CoachReviewApiService {
  static final CoachReviewApiService _instance = CoachReviewApiService._internal();
  factory CoachReviewApiService() => _instance;
  CoachReviewApiService._internal();

  static const Duration _timeout = Duration(seconds: 10);

  Map<String, String> _headers({bool includeDemoKey = false}) {
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (includeDemoKey && ApiConstants.reviewDemoKey.trim().isNotEmpty) {
      headers['X-Review-Demo-Key'] = ApiConstants.reviewDemoKey.trim();
    }
    return headers;
  }

  /// 1. GET /api/v1/player/coaches
  Future<CoachReviewApiResult<List<Map<String, dynamic>>>> fetchCoaches({
    String? search,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final baseUri = Uri.parse(ApiConstants.playerCoaches);
      final queryParams = <String, String>{
        'limit': '$limit',
        'offset': '$offset',
        if (search != null && search.trim().isNotEmpty)
          'search': search.trim().length > 100
              ? search.trim().substring(0, 100)
              : search.trim(),
      };
      final uri = baseUri.replace(queryParameters: queryParams);
      final response = await http
          .get(uri, headers: _headers())
          .timeout(_timeout);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(
          utf8.decode(response.bodyBytes, allowMalformed: true),
        );
        final List<dynamic> rawItems;
        if (decoded is Map && decoded['items'] is List) {
          rawItems = decoded['items'] as List<dynamic>;
        } else if (decoded is List) {
          rawItems = decoded;
        } else {
          rawItems = const [];
        }

        final coaches = rawItems
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();

        return CoachReviewApiResult(
          success: true,
          statusCode: response.statusCode,
          data: coaches,
        );
      }

      return CoachReviewApiResult(
        success: false,
        statusCode: response.statusCode,
        error: 'HTTP ${response.statusCode}',
      );
    } catch (e) {
      debugPrint('[CoachReviewApiService] fetchCoaches error: $e');
      return CoachReviewApiResult(
        success: false,
        error: e.toString(),
      );
    }
  }

  /// 1b. GET /api/v1/player/coaches/{coach_id}
  Future<CoachReviewApiResult<Map<String, dynamic>>> fetchCoachProfile(
    String coachId,
  ) async {
    try {
      final response = await http
          .get(
            Uri.parse(ApiConstants.playerCoachDetail(coachId)),
            headers: _headers(),
          )
          .timeout(_timeout);

      final bodyText = utf8.decode(response.bodyBytes, allowMalformed: true);
      if (response.statusCode == 200) {
        final decoded = jsonDecode(bodyText);
        if (decoded is Map) {
          final map = Map<String, dynamic>.from(decoded);
          final nested = map['coach'] ?? map['data'];
          final payload = nested is Map
              ? Map<String, dynamic>.from(nested)
              : map;
          return CoachReviewApiResult(
            success: true,
            statusCode: response.statusCode,
            data: payload,
          );
        }
        return CoachReviewApiResult(
          success: false,
          statusCode: response.statusCode,
          error: 'Invalid coach profile response',
        );
      }

      return CoachReviewApiResult(
        success: false,
        statusCode: response.statusCode,
        error: _formatHttpError(response.statusCode, bodyText),
      );
    } catch (e) {
      debugPrint('[CoachReviewApiService] fetchCoachProfile error: $e');
      return CoachReviewApiResult(
        success: false,
        error: e.toString(),
      );
    }
  }

  /// 2. POST /api/v1/player/review-requests
  Future<CoachReviewApiResult<Map<String, dynamic>>> createReviewRequest({
    required int playerId,
    required String coachId,
    required String topic,
    required String question,
    int? sessionId,
    int? overNumber,
    int? ballNumber,
    String? videoPath,
  }) async {
    try {
      final int? validSessionId = (sessionId != null && sessionId > 0) ? sessionId : null;
      final int? validOverNumber =
          (validSessionId != null && overNumber != null && overNumber > 0) ? overNumber : null;
      final int? validBallNumber =
          (validOverNumber != null && ballNumber != null && ballNumber >= 1 && ballNumber <= 6)
              ? ballNumber
              : null;
      final String? trimmedVideoPath = videoPath?.trim();
      final String? validVideoPath = (validSessionId != null &&
              trimmedVideoPath != null &&
              trimmedVideoPath.isNotEmpty &&
              !trimmedVideoPath.startsWith('http://') &&
              !trimmedVideoPath.startsWith('https://'))
          ? (trimmedVideoPath.length > 512
              ? trimmedVideoPath.substring(0, 512)
              : trimmedVideoPath)
          : null;

      final payload = <String, dynamic>{
        'player_id': playerId,
        'coach_id': coachId,
        'topic': topic,
        'question': question,
        'session_id': ?validSessionId,
        'over_number': ?validOverNumber,
        'ball_number': ?validBallNumber,
        'video_path': ?validVideoPath,
      };

      final response = await http
          .post(
            Uri.parse(ApiConstants.playerReviewRequests),
            headers: _headers(includeDemoKey: true),
            body: jsonEncode(payload),
          )
          .timeout(_timeout);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        return CoachReviewApiResult(
          success: true,
          statusCode: response.statusCode,
          data: decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{},
        );
      }

      return CoachReviewApiResult(
        success: false,
        statusCode: response.statusCode,
        error: _formatHttpError(response.statusCode, response.body),
      );
    } catch (e) {
      debugPrint('[CoachReviewApiService] createReviewRequest error: $e');
      return CoachReviewApiResult(
        success: false,
        error: e.toString(),
      );
    }
  }

  /// 3. `GET /api/v1/player/review-requests?player_id=<Matrix player ID>`
  Future<CoachReviewApiResult<List<Map<String, dynamic>>>> fetchPlayerReviewRequests(
    int playerId,
  ) async {
    try {
      final response = await http
          .get(
            Uri.parse(ApiConstants.playerReviewRequestsForPlayer(playerId)),
            headers: _headers(includeDemoKey: true),
          )
          .timeout(_timeout);

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final List<dynamic> rawItems;
        if (decoded is Map && decoded['items'] is List) {
          rawItems = decoded['items'] as List<dynamic>;
        } else if (decoded is List) {
          rawItems = decoded;
        } else {
          rawItems = const [];
        }

        final items = rawItems
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();

        return CoachReviewApiResult(
          success: true,
          statusCode: response.statusCode,
          data: items,
        );
      }

      return CoachReviewApiResult(
        success: false,
        statusCode: response.statusCode,
        error: _formatHttpError(response.statusCode, response.body),
      );
    } catch (e) {
      debugPrint('[CoachReviewApiService] fetchPlayerReviewRequests error: $e');
      return CoachReviewApiResult(
        success: false,
        error: e.toString(),
      );
    }
  }

  String _formatHttpError(int statusCode, String body) {
    final trimmed = body.trim();
    if (trimmed.isEmpty || trimmed.startsWith('<!DOCTYPE') || trimmed.startsWith('<html')) {
      return 'HTTP $statusCode';
    }
    final snippet = trimmed.length > 160 ? '${trimmed.substring(0, 160)}...' : trimmed;
    return 'HTTP $statusCode: $snippet';
  }
}
