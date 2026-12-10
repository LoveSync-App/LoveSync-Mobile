import 'package:flutter_test/flutter_test.dart';
import 'package:lovesync_mobile/features/location/data/services/route_directions_service.dart';

void main() {
  test('RouteDirectionsResult formats distance and duration in Vietnamese', () {
    final shortRoute = RouteDirectionsService.buildStraightLineFallback(
      fromLat: 10.7769,
      fromLng: 106.7009,
      toLat: 10.7805,
      toLng: 106.7020,
      mode: RouteTravelMode.walking,
    );

    expect(shortRoute.isFallbackStraightLine, isTrue);
    expect(shortRoute.points.length, 2);
    expect(shortRoute.formattedDistance.endsWith('m'), isTrue);
    expect(shortRoute.formattedDuration.contains('phút'), isTrue);

    const longRoute = RouteDirectionsResult(
      points: [],
      distanceMeters: 42500,
      durationSeconds: 5400,
      mode: RouteTravelMode.driving,
    );
    expect(longRoute.formattedDistance, '43 km');
    expect(longRoute.formattedDuration, '1 giờ 30 phút');
  });
}
