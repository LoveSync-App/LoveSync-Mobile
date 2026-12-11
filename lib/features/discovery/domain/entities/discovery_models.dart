import 'package:lovesync_mobile/core/constants/api_constants.dart';

class QuizOption {
  const QuizOption({
    required this.key,
    required this.label,
    required this.trait,
  });

  final String key;
  final String label;
  final String trait;

  factory QuizOption.fromJson(Map<String, dynamic> json) {
    return QuizOption(
      key: json['key']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      trait: json['trait']?.toString() ?? '',
    );
  }
}

class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.category,
    required this.question,
    required this.options,
  });

  final String id;
  final String category;
  final String question;
  final List<QuizOption> options;

  factory QuizQuestion.fromJson(Map<String, dynamic> json) {
    final rawOptions = (json['options'] as List?) ?? const [];
    return QuizQuestion(
      id: json['id']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      question: json['question']?.toString() ?? '',
      options: rawOptions
          .whereType<Map>()
          .map((e) => QuizOption.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class QuizAnswerItem {
  const QuizAnswerItem({
    required this.questionId,
    required this.answerKey,
    required this.answerText,
  });

  final String questionId;
  final String answerKey;
  final String answerText;

  factory QuizAnswerItem.fromJson(Map<String, dynamic> json) {
    return QuizAnswerItem(
      questionId: json['questionId']?.toString() ?? '',
      answerKey: json['answerKey']?.toString() ?? '',
      answerText: json['answerText']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'questionId': questionId,
    'answerKey': answerKey,
    'answerText': answerText,
  };
}

class DiscoveryAiPersona {
  const DiscoveryAiPersona({
    required this.vibeTitle,
    required this.vibeSummary,
    required this.communicationStyle,
    required this.loveLanguage,
  });

  final String vibeTitle;
  final String vibeSummary;
  final String communicationStyle;
  final String loveLanguage;

  factory DiscoveryAiPersona.fromJson(Map<String, dynamic> json) {
    return DiscoveryAiPersona(
      vibeTitle: json['vibeTitle']?.toString() ?? '',
      vibeSummary: json['vibeSummary']?.toString() ?? '',
      communicationStyle: json['communicationStyle']?.toString() ?? '',
      loveLanguage: json['loveLanguage']?.toString() ?? '',
    );
  }
}

class DiscoveryPreferences {
  const DiscoveryPreferences({
    this.minAge = 18,
    this.maxAge = 35,
    this.maxDistanceKm = 50,
  });

  final int minAge;
  final int maxAge;
  final int maxDistanceKm;

  factory DiscoveryPreferences.fromJson(Map<String, dynamic> json) {
    return DiscoveryPreferences(
      minAge: (json['minAge'] as num?)?.toInt() ?? 18,
      maxAge: (json['maxAge'] as num?)?.toInt() ?? 35,
      maxDistanceKm: (json['maxDistanceKm'] as num?)?.toInt() ?? 50,
    );
  }

  Map<String, dynamic> toJson() => {
    'minAge': minAge,
    'maxAge': maxAge,
    'maxDistanceKm': maxDistanceKm,
  };
}

class DiscoveryProfile {
  const DiscoveryProfile({
    required this.userId,
    required this.name,
    required this.avatar,
    required this.gender,
    required this.interestedIn,
    required this.birthYear,
    required this.age,
    required this.bio,
    required this.photos,
    required this.interests,
    required this.province,
    required this.preferences,
    required this.quizAnswers,
    this.isVisible = true,
    this.aiPersona,
  });

  final String userId;
  final String name;
  final String avatar;
  final String gender;
  final List<String> interestedIn;
  final int birthYear;
  final int age;
  final String bio;
  final List<String> photos;
  final List<String> interests;
  final String province;
  final DiscoveryPreferences preferences;
  final List<QuizAnswerItem> quizAnswers;
  final bool isVisible;
  final DiscoveryAiPersona? aiPersona;

  factory DiscoveryProfile.fromJson(Map<String, dynamic> json) {
    final rawPhotos = (json['photos'] as List?) ?? const [];
    final rawInterests = (json['interests'] as List?) ?? const [];
    final rawInterestedIn = (json['interestedIn'] as List?) ?? const [];
    final rawQuiz = (json['quizAnswers'] as List?) ?? const [];
    final prefsMap = json['preferences'] is Map
        ? Map<String, dynamic>.from(json['preferences'] as Map)
        : <String, dynamic>{};
    final personaMap = json['aiPersona'] is Map
        ? Map<String, dynamic>.from(json['aiPersona'] as Map)
        : null;

    return DiscoveryProfile(
      userId: json['userId']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      avatar: ApiConstants.resolveMediaUrl(json['avatar']?.toString() ?? ''),
      gender: json['gender']?.toString() ?? 'OTHER',
      interestedIn: rawInterestedIn.map((e) => e.toString()).toList(),
      birthYear: (json['birthYear'] as num?)?.toInt() ?? 2000,
      age: (json['age'] as num?)?.toInt() ?? 24,
      bio: json['bio']?.toString() ?? '',
      photos: rawPhotos
          .map((e) => ApiConstants.resolveMediaUrl(e.toString()))
          .where((e) => e.isNotEmpty)
          .toList(),
      interests: rawInterests.map((e) => e.toString()).toList(),
      province: json['province']?.toString() ?? '',
      preferences: DiscoveryPreferences.fromJson(prefsMap),
      quizAnswers: rawQuiz
          .whereType<Map>()
          .map((e) => QuizAnswerItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      isVisible: json['isVisible'] != false,
      aiPersona: personaMap != null
          ? DiscoveryAiPersona.fromJson(personaMap)
          : null,
    );
  }
}

class FeedCandidate {
  const FeedCandidate({
    required this.userId,
    required this.name,
    required this.avatar,
    required this.age,
    required this.gender,
    required this.bio,
    required this.photos,
    required this.interests,
    required this.province,
    required this.compatibilityScore,
    required this.compatibilityReason,
    required this.sharedInterests,
    this.distanceKm,
    this.aiPersona,
  });

  final String userId;
  final String name;
  final String avatar;
  final int age;
  final String gender;
  final String bio;
  final List<String> photos;
  final List<String> interests;
  final String province;
  final int? distanceKm;
  final DiscoveryAiPersona? aiPersona;
  final int compatibilityScore;
  final String compatibilityReason;
  final List<String> sharedInterests;

  factory FeedCandidate.fromJson(Map<String, dynamic> json) {
    final rawPhotos = (json['photos'] as List?) ?? const [];
    final rawInterests = (json['interests'] as List?) ?? const [];
    final rawShared = (json['sharedInterests'] as List?) ?? const [];
    final personaMap = json['aiPersona'] is Map
        ? Map<String, dynamic>.from(json['aiPersona'] as Map)
        : null;

    return FeedCandidate(
      userId: json['userId']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Người dùng LoveSync',
      avatar: ApiConstants.resolveMediaUrl(json['avatar']?.toString() ?? ''),
      age: (json['age'] as num?)?.toInt() ?? 22,
      gender: json['gender']?.toString() ?? 'OTHER',
      bio: json['bio']?.toString() ?? '',
      photos: rawPhotos
          .map((e) => ApiConstants.resolveMediaUrl(e.toString()))
          .where((e) => e.isNotEmpty)
          .toList(),
      interests: rawInterests.map((e) => e.toString()).toList(),
      province: json['province']?.toString() ?? '',
      distanceKm: (json['distanceKm'] as num?)?.toInt(),
      aiPersona: personaMap != null
          ? DiscoveryAiPersona.fromJson(personaMap)
          : null,
      compatibilityScore: (json['compatibilityScore'] as num?)?.toInt() ?? 78,
      compatibilityReason: json['compatibilityReason']?.toString() ?? '',
      sharedInterests: rawShared.map((e) => e.toString()).toList(),
    );
  }
}

class MatchPreview {
  const MatchPreview({
    required this.id,
    required this.partnerId,
    required this.partnerName,
    required this.partnerAvatar,
    required this.compatibilityScore,
    required this.compatibilityReason,
    required this.aiIcebreakers,
  });

  final String id;
  final String partnerId;
  final String partnerName;
  final String partnerAvatar;
  final int compatibilityScore;
  final String compatibilityReason;
  final List<String> aiIcebreakers;

  factory MatchPreview.fromJson(Map<String, dynamic> json) {
    final rawIcebreakers = (json['aiIcebreakers'] as List?) ?? const [];
    return MatchPreview(
      id: json['id']?.toString() ?? '',
      partnerId: json['partnerId']?.toString() ?? '',
      partnerName: json['partnerName']?.toString() ?? '',
      partnerAvatar: ApiConstants.resolveMediaUrl(
        json['partnerAvatar']?.toString() ?? '',
      ),
      compatibilityScore: (json['compatibilityScore'] as num?)?.toInt() ?? 80,
      compatibilityReason: json['compatibilityReason']?.toString() ?? '',
      aiIcebreakers: rawIcebreakers.map((e) => e.toString()).toList(),
    );
  }
}

class SwipeResult {
  const SwipeResult({required this.matched, this.match});

  final bool matched;
  final MatchPreview? match;

  factory SwipeResult.fromJson(Map<String, dynamic> json) {
    final matchMap = json['match'] is Map
        ? Map<String, dynamic>.from(json['match'] as Map)
        : null;
    return SwipeResult(
      matched: json['matched'] == true,
      match: matchMap != null ? MatchPreview.fromJson(matchMap) : null,
    );
  }
}

class DiscoveryQuizCatalog {
  const DiscoveryQuizCatalog({
    required this.questions,
    required this.interests,
  });

  final List<QuizQuestion> questions;
  final List<String> interests;
}

class LikeReceivedItem {
  const LikeReceivedItem({
    required this.userId,
    required this.name,
    required this.avatar,
    required this.age,
    required this.province,
    required this.bio,
    required this.interests,
    required this.compatibilityScore,
    required this.compatibilityReason,
  });

  final String userId;
  final String name;
  final String avatar;
  final int age;
  final String province;
  final String bio;
  final List<String> interests;
  final int compatibilityScore;
  final String compatibilityReason;

  factory LikeReceivedItem.fromJson(Map<String, dynamic> json) {
    final rawInterests = (json['interests'] as List?) ?? const [];
    return LikeReceivedItem(
      userId: json['userId']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Người dùng LoveSync',
      avatar: ApiConstants.resolveMediaUrl(json['avatar']?.toString() ?? ''),
      age: (json['age'] as num?)?.toInt() ?? 22,
      province: json['province']?.toString() ?? '',
      bio: json['bio']?.toString() ?? '',
      interests: rawInterests.map((e) => e.toString()).toList(),
      compatibilityScore: (json['compatibilityScore'] as num?)?.toInt() ?? 80,
      compatibilityReason: json['compatibilityReason']?.toString() ?? '',
    );
  }
}

class MatchSummary {
  const MatchSummary({
    required this.id,
    required this.partnerId,
    required this.partnerName,
    required this.partnerAvatar,
    required this.compatibilityScore,
    required this.compatibilityReason,
    required this.aiIcebreakers,
    this.partnerAge,
    this.partnerProvince = '',
    this.coupleRequestBy,
    this.lastMessagePreview = '',
    this.lastMessageAt,
  });

  final String id;
  final String partnerId;
  final String partnerName;
  final String partnerAvatar;
  final int? partnerAge;
  final String partnerProvince;
  final int compatibilityScore;
  final String compatibilityReason;
  final List<String> aiIcebreakers;
  final String? coupleRequestBy;
  final String lastMessagePreview;
  final DateTime? lastMessageAt;

  factory MatchSummary.fromJson(Map<String, dynamic> json) {
    final rawIcebreakers = (json['aiIcebreakers'] as List?) ?? const [];
    final rawTime = json['lastMessageAt']?.toString();
    return MatchSummary(
      id: json['id']?.toString() ?? '',
      partnerId: json['partnerId']?.toString() ?? '',
      partnerName: json['partnerName']?.toString() ?? 'Người dùng LoveSync',
      partnerAvatar: ApiConstants.resolveMediaUrl(
        json['partnerAvatar']?.toString() ?? '',
      ),
      partnerAge: (json['partnerAge'] as num?)?.toInt(),
      partnerProvince: json['partnerProvince']?.toString() ?? '',
      compatibilityScore: (json['compatibilityScore'] as num?)?.toInt() ?? 80,
      compatibilityReason: json['compatibilityReason']?.toString() ?? '',
      aiIcebreakers: rawIcebreakers.map((e) => e.toString()).toList(),
      coupleRequestBy: json['coupleRequestBy']?.toString(),
      lastMessagePreview: json['lastMessagePreview']?.toString() ?? '',
      lastMessageAt: rawTime != null ? DateTime.tryParse(rawTime) : null,
    );
  }
}

class MatchMessageItem {
  const MatchMessageItem({
    required this.id,
    required this.matchId,
    required this.senderId,
    required this.type,
    required this.content,
    required this.imageUrl,
    required this.createdAt,
  });

  final String id;
  final String matchId;
  final String senderId;
  final String type;
  final String content;
  final String imageUrl;
  final DateTime createdAt;

  factory MatchMessageItem.fromJson(Map<String, dynamic> json) {
    final rawTime = json['createdAt']?.toString();
    return MatchMessageItem(
      id: json['id']?.toString() ?? '',
      matchId: json['matchId']?.toString() ?? '',
      senderId: json['senderId']?.toString() ?? '',
      type: json['type']?.toString() ?? 'TEXT',
      content: json['content']?.toString() ?? '',
      imageUrl: ApiConstants.resolveMediaUrl(
        json['imageUrl']?.toString() ?? '',
      ),
      createdAt: (rawTime != null ? DateTime.tryParse(rawTime) : null) ??
          DateTime.now(),
    );
  }
}

class MatchMessagesResponse {
  const MatchMessagesResponse({
    required this.matchId,
    required this.status,
    required this.aiIcebreakers,
    required this.messages,
    this.coupleRequestBy,
  });

  final String matchId;
  final String status;
  final String? coupleRequestBy;
  final List<String> aiIcebreakers;
  final List<MatchMessageItem> messages;

  factory MatchMessagesResponse.fromJson(Map<String, dynamic> json) {
    final rawIce = (json['aiIcebreakers'] as List?) ?? const [];
    final rawMsgs = (json['messages'] as List?) ?? const [];
    return MatchMessagesResponse(
      matchId: json['matchId']?.toString() ?? '',
      status: json['status']?.toString() ?? 'ACTIVE',
      coupleRequestBy: json['coupleRequestBy']?.toString(),
      aiIcebreakers: rawIce.map((e) => e.toString()).toList(),
      messages: rawMsgs
          .whereType<Map>()
          .map((e) => MatchMessageItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class CoupleRequestResult {
  const CoupleRequestResult({
    required this.upgraded,
    this.coupleId,
    this.coupleRequestBy,
  });

  final bool upgraded;
  final String? coupleId;
  final String? coupleRequestBy;

  factory CoupleRequestResult.fromJson(Map<String, dynamic> json) {
    return CoupleRequestResult(
      upgraded: json['upgraded'] == true,
      coupleId: json['coupleId']?.toString(),
      coupleRequestBy: json['coupleRequestBy']?.toString(),
    );
  }
}
