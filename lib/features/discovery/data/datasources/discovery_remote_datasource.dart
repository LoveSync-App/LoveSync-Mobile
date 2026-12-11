import 'package:dio/dio.dart';
import 'package:lovesync_mobile/core/constants/api_constants.dart';
import 'package:lovesync_mobile/features/discovery/domain/entities/discovery_models.dart';

class DiscoveryRemoteDatasource {
  DiscoveryRemoteDatasource(this._dio);

  final Dio _dio;

  Future<DiscoveryQuizCatalog> getQuizQuestions() async {
    final response = await _dio.get('/discovery/quiz-questions');
    final data = Map<String, dynamic>.from(response.data['data'] as Map);
    final rawQuestions = (data['questions'] as List?) ?? const [];
    final rawInterests = (data['interests'] as List?) ?? const [];
    return DiscoveryQuizCatalog(
      questions: rawQuestions
          .whereType<Map>()
          .map((e) => QuizQuestion.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      interests: rawInterests.map((e) => e.toString()).toList(),
    );
  }

  Future<DiscoveryProfile?> getMyProfile() async {
    final response = await _dio.get('/discovery/profile/me');
    final data = Map<String, dynamic>.from(response.data['data'] as Map);
    if (data['hasProfile'] != true || data['profile'] == null) {
      return null;
    }
    return DiscoveryProfile.fromJson(
      Map<String, dynamic>.from(data['profile'] as Map),
    );
  }

  Future<DiscoveryProfile> upsertMyProfile({
    required String gender,
    required List<String> interestedIn,
    required int birthYear,
    required String bio,
    required List<String> photos,
    required List<String> interests,
    required String province,
    required DiscoveryPreferences preferences,
    required List<QuizAnswerItem> quizAnswers,
    double? latitude,
    double? longitude,
    bool isVisible = true,
  }) async {
    final payload = <String, dynamic>{
      'gender': gender,
      'interestedIn': interestedIn,
      'birthYear': birthYear,
      'bio': bio,
      'photos': photos,
      'interests': interests,
      'province': province,
      'preferences': preferences.toJson(),
      'quizAnswers': quizAnswers.map((e) => e.toJson()).toList(),
      'isVisible': isVisible,
    };
    if (latitude != null && longitude != null) {
      payload['latitude'] = latitude;
      payload['longitude'] = longitude;
    }

    final response = await _dio.put(
      '/discovery/profile',
      data: payload,
      options: Options(receiveTimeout: const Duration(seconds: 30)),
    );
    final data = Map<String, dynamic>.from(response.data['data'] as Map);
    return DiscoveryProfile.fromJson(
      Map<String, dynamic>.from(data['profile'] as Map),
    );
  }

  Future<void> updatePreferences({
    required List<String> interestedIn,
    required int minAge,
    required int maxAge,
    required int maxDistanceKm,
    bool? isVisible,
    String? province,
  }) async {
    await _dio.patch(
      '/discovery/preferences',
      data: {
        'interestedIn': interestedIn,
        'minAge': minAge,
        'maxAge': maxAge,
        'maxDistanceKm': maxDistanceKm,
        'isVisible': ?isVisible,
        'province': ?province,
      },
    );
  }

  Future<void> updateLocation({
    required double latitude,
    required double longitude,
    String? province,
  }) async {
    await _dio.patch(
      '/discovery/location',
      data: {
        'latitude': latitude,
        'longitude': longitude,
        if (province != null && province.isNotEmpty) 'province': province,
      },
    );
  }

  Future<List<FeedCandidate>> getFeed({int limit = 15}) async {
    final response = await _dio.get(
      '/discovery/feed',
      queryParameters: {'limit': limit},
      options: Options(receiveTimeout: const Duration(seconds: 30)),
    );
    final list = (response.data['data'] as List?) ?? const [];
    return list
        .whereType<Map>()
        .map((e) => FeedCandidate.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<SwipeResult> swipe({
    required String targetUserId,
    required String action,
  }) async {
    final response = await _dio.post(
      '/discovery/swipes',
      data: {'targetUserId': targetUserId, 'action': action},
      options: Options(receiveTimeout: const Duration(seconds: 30)),
    );
    final data = Map<String, dynamic>.from(response.data['data'] as Map);
    return SwipeResult.fromJson(data);
  }

  Future<String> uploadPhoto(String filePath) async {
    final formData = FormData.fromMap({
      'image': await MultipartFile.fromFile(filePath),
    });
    final response = await _dio.post('/upload/image', data: formData);
    final data = Map<String, dynamic>.from(response.data['data'] as Map);
    final rawUrl = data['url']?.toString() ?? '';
    return ApiConstants.resolveMediaUrl(rawUrl);
  }

  Future<List<LikeReceivedItem>> getLikesReceived() async {
    final response = await _dio.get('/discovery/likes-received');
    final list = (response.data['data'] as List?) ?? const [];
    return list
        .whereType<Map>()
        .map((e) => LikeReceivedItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<MatchSummary>> getMatches() async {
    final response = await _dio.get('/discovery/matches');
    final list = (response.data['data'] as List?) ?? const [];
    return list
        .whereType<Map>()
        .map((e) => MatchSummary.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<MatchMessagesResponse> getMatchMessages(
    String matchId, {
    int limit = 50,
  }) async {
    final response = await _dio.get(
      '/discovery/matches/$matchId/messages',
      queryParameters: {'limit': limit},
    );
    final data = Map<String, dynamic>.from(response.data['data'] as Map);
    return MatchMessagesResponse.fromJson(data);
  }

  Future<MatchMessageItem> sendMatchMessage({
    required String matchId,
    String type = 'TEXT',
    String content = '',
    String imageUrl = '',
  }) async {
    final response = await _dio.post(
      '/discovery/matches/$matchId/messages',
      data: {
        'type': type,
        'content': content,
        if (imageUrl.isNotEmpty) 'imageUrl': imageUrl,
      },
    );
    final data = Map<String, dynamic>.from(response.data['data'] as Map);
    return MatchMessageItem.fromJson(data);
  }

  Future<void> unmatch(String matchId) async {
    await _dio.delete('/discovery/matches/$matchId');
  }

  Future<CoupleRequestResult> requestOfficialCouple(String matchId) async {
    final response = await _dio.post(
      '/discovery/matches/$matchId/couple-request',
    );
    final data = Map<String, dynamic>.from(response.data['data'] as Map);
    return CoupleRequestResult.fromJson(data);
  }
}
