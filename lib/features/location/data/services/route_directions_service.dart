import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

enum RouteTravelMode {
  driving(osrmProfile: 'driving', googleMapsMode: 'driving', label: 'Lái xe'),
  walking(osrmProfile: 'foot', googleMapsMode: 'walking', label: 'Đi bộ');

  const RouteTravelMode({
    required this.osrmProfile,
    required this.googleMapsMode,
    required this.label,
  });

  final String osrmProfile;
  final String googleMapsMode;
  final String label;
}

class RouteDirectionsResult {
  const RouteDirectionsResult({
    required this.points,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.mode,
    this.isFallbackStraightLine = false,
  });

  final List<LatLng> points;
  final double distanceMeters;
  final int durationSeconds;
  final RouteTravelMode mode;
  final bool isFallbackStraightLine;

  String get formattedDistance {
    if (distanceMeters < 1000) {
      return '${distanceMeters.round()} m';
    }
    final km = distanceMeters / 1000;
    return km >= 10
        ? '${km.toStringAsFixed(0)} km'
        : '${km.toStringAsFixed(1)} km';
  }

  String get formattedDuration {
    final totalMinutes = (durationSeconds / 60).ceil().clamp(1, 99999);
    if (totalMinutes < 60) {
      return '$totalMinutes phút';
    }
    final hours = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;
    return mins == 0 ? '$hours giờ' : '$hours giờ $mins phút';
  }
}

class RouteDirectionsService {
  RouteDirectionsService({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 7),
              receiveTimeout: const Duration(seconds: 8),
            ),
          );

  final Dio _dio;

  Future<RouteDirectionsResult> fetchRoute({
    required double fromLat,
    required double fromLng,
    required double toLat,
    required double toLng,
    RouteTravelMode mode = RouteTravelMode.driving,
  }) async {
    final url =
        'https://router.project-osrm.org/route/v1/${mode.osrmProfile}/'
        '$fromLng,$fromLat;$toLng,$toLat'
        '?overview=full&geometries=geojson';

    try {
      final response = await _dio.get<Map<String, dynamic>>(url);
      final data = response.data;
      final routes = data?['routes'];
      if (routes is List && routes.isNotEmpty) {
        final first = routes.first as Map<String, dynamic>;
        final geometry = first['geometry'] as Map<String, dynamic>?;
        final rawCoords = geometry?['coordinates'];
        final distance = (first['distance'] as num?)?.toDouble();
        final duration = (first['duration'] as num?)?.round();

        if (rawCoords is List &&
            rawCoords.length >= 2 &&
            distance != null &&
            duration != null) {
          final points = <LatLng>[];
          for (final coord in rawCoords) {
            if (coord is List && coord.length >= 2) {
              final lng = (coord[0] as num).toDouble();
              final lat = (coord[1] as num).toDouble();
              points.add(LatLng(lat, lng));
            }
          }
          if (points.length >= 2) {
            return RouteDirectionsResult(
              points: points,
              distanceMeters: distance,
              durationSeconds: duration,
              mode: mode,
            );
          }
        }
      }
    } catch (_) {
      // Fallback sang đường chim bay nếu OSRM tạm thời không phản hồi.
    }

    return buildStraightLineFallback(
      fromLat: fromLat,
      fromLng: fromLng,
      toLat: toLat,
      toLng: toLng,
      mode: mode,
    );
  }

  static RouteDirectionsResult buildStraightLineFallback({
    required double fromLat,
    required double fromLng,
    required double toLat,
    required double toLng,
    required RouteTravelMode mode,
  }) {
    final distanceMeters = Geolocator.distanceBetween(
      fromLat,
      fromLng,
      toLat,
      toLng,
    );
    // Ước tính tốc độ trung bình trong đô thị: lái xe ~28 km/h, đi bộ ~4.8 km/h.
    final metersPerSecond = mode == RouteTravelMode.driving ? 7.8 : 1.33;
    final durationSeconds = (distanceMeters / metersPerSecond).round();

    return RouteDirectionsResult(
      points: [LatLng(fromLat, fromLng), LatLng(toLat, toLng)],
      distanceMeters: distanceMeters,
      durationSeconds: durationSeconds,
      mode: mode,
      isFallbackStraightLine: true,
    );
  }

  static Future<bool> openExternalMaps({
    required double toLat,
    required double toLng,
    RouteTravelMode mode = RouteTravelMode.driving,
    double? fromLat,
    double? fromLng,
  }) async {
    final params = <String, String>{
      'api': '1',
      'destination': '$toLat,$toLng',
      'travelmode': mode.googleMapsMode,
    };
    if (fromLat != null && fromLng != null) {
      params['origin'] = '$fromLat,$fromLng';
    }

    final googleMapsUri = Uri.https(
      'www.google.com',
      '/maps/dir/',
      params,
    );

    if (await launchUrl(googleMapsUri, mode: LaunchMode.externalApplication)) {
      return true;
    }

    final geoUri = Uri.parse('geo:$toLat,$toLng?q=$toLat,$toLng');
    return launchUrl(geoUri, mode: LaunchMode.externalApplication);
  }
}
