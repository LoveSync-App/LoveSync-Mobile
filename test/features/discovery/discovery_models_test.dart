import 'package:flutter_test/flutter_test.dart';
import 'package:lovesync_mobile/features/discovery/domain/entities/discovery_models.dart';

void main() {
  group('Discovery models parsing', () {
    test('FeedCandidate parses compatibility, persona, and shared interests', () {
      final candidate = FeedCandidate.fromJson({
        'userId': 'u123',
        'name': 'Minh Anh',
        'avatar': 'https://cdn.example.com/a.jpg',
        'age': 23,
        'gender': 'FEMALE',
        'bio': 'Thích cà phê sáng',
        'photos': ['https://cdn.example.com/1.jpg'],
        'interests': ['Cà phê', 'Du lịch'],
        'province': 'TP. Hồ Chí Minh',
        'distanceKm': 4,
        'compatibilityScore': 91,
        'compatibilityReason': 'Cùng thích cà phê và du lịch cuối tuần.',
        'sharedInterests': ['Cà phê'],
        'aiPersona': {
          'vibeTitle': 'Năng động & Ấm áp',
          'vibeSummary': 'Yêu thích trải nghiệm mới.',
          'communicationStyle': 'Chân thành',
          'loveLanguage': 'Thời gian chất lượng',
        },
      });

      expect(candidate.userId, 'u123');
      expect(candidate.age, 23);
      expect(candidate.compatibilityScore, 91);
      expect(candidate.distanceKm, 4);
      expect(candidate.sharedInterests, ['Cà phê']);
      expect(candidate.aiPersona?.vibeTitle, 'Năng động & Ấm áp');
    });

    test('SwipeResult parses matched payload with AI icebreakers', () {
      final res = SwipeResult.fromJson({
        'matched': true,
        'match': {
          'id': 'm1',
          'partnerId': 'u123',
          'partnerName': 'Minh Anh',
          'partnerAvatar': '',
          'compatibilityScore': 91,
          'compatibilityReason': 'Rất hợp gu!',
          'aiIcebreakers': ['Chào bạn!', 'Cà phê nhé?'],
        },
      });

      expect(res.matched, isTrue);
      expect(res.match?.id, 'm1');
      expect(res.match?.aiIcebreakers.length, 2);
    });
  });
}
