import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class LocationMapMarker {
  const LocationMapMarker({
    required this.latitude,
    required this.longitude,
    required this.color,
    required this.icon,
    this.onTap,
  });

  final double latitude;
  final double longitude;
  final Color color;
  final IconData icon;
  final VoidCallback? onTap;
}

class LocationMap extends StatefulWidget {
  const LocationMap({
    super.key,
    required this.markers,
    this.routePoints = const [],
    this.routeColor,
    this.isDashedRoute = false,
    this.zoom = 16,
    this.interactive = true,
  });

  final List<LocationMapMarker> markers;
  final List<LatLng> routePoints;
  final Color? routeColor;
  final bool isDashedRoute;
  final double zoom;
  final bool interactive;

  @override
  State<LocationMap> createState() => _LocationMapState();
}

class _LocationMapState extends State<LocationMap> {
  final MapController _controller = MapController();

  @override
  void didUpdateWidget(covariant LocationMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_positionsChanged(oldWidget.markers, widget.markers) ||
        _routeChanged(oldWidget.routePoints, widget.routePoints)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _fitMarkers());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final center = widget.markers.isEmpty
        ? const LatLng(10.7769, 106.7009)
        : LatLng(widget.markers.first.latitude, widget.markers.first.longitude);
    final routeColor = widget.routeColor ?? const Color(0xFFEC3B76);

    return IgnorePointer(
      ignoring: !widget.interactive,
      child: FlutterMap(
        mapController: _controller,
        options: MapOptions(
          initialCenter: center,
          initialZoom: widget.zoom,
          interactionOptions: InteractionOptions(
            flags: widget.interactive
                ? InteractiveFlag.all
                : InteractiveFlag.none,
          ),
          onMapReady: _fitMarkers,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.example.lovesync_mobile',
          ),
          if (widget.routePoints.length >= 2)
            PolylineLayer(
              polylines: [
                Polyline(
                  points: widget.routePoints,
                  strokeWidth: 7,
                  color: Colors.white.withValues(alpha: 0.85),
                  pattern: widget.isDashedRoute
                      ? const StrokePattern.dotted()
                      : const StrokePattern.solid(),
                ),
                Polyline(
                  points: widget.routePoints,
                  strokeWidth: 4.5,
                  color: routeColor,
                  pattern: widget.isDashedRoute
                      ? const StrokePattern.dotted()
                      : const StrokePattern.solid(),
                ),
              ],
            ),
          MarkerLayer(
            markers: widget.markers
                .map(
                  (marker) => Marker(
                    point: LatLng(marker.latitude, marker.longitude),
                    width: 52,
                    height: 52,
                    child: _MapPin(marker: marker),
                  ),
                )
                .toList(),
          ),
          const RichAttributionWidget(
            attributions: [TextSourceAttribution('OpenStreetMap contributors')],
          ),
        ],
      ),
    );
  }

  void _fitMarkers() {
    if (!mounted) return;
    final allCoords = <LatLng>[
      ...widget.markers.map((m) => LatLng(m.latitude, m.longitude)),
      ...widget.routePoints,
    ];
    if (allCoords.isEmpty) return;
    if (allCoords.length == 1) {
      _controller.move(allCoords.first, widget.zoom);
      return;
    }

    _controller.fitCamera(
      CameraFit.coordinates(
        coordinates: allCoords,
        padding: const EdgeInsets.fromLTRB(56, 96, 56, 260),
        maxZoom: widget.zoom,
      ),
    );
  }

  bool _positionsChanged(
    List<LocationMapMarker> oldMarkers,
    List<LocationMapMarker> newMarkers,
  ) {
    if (oldMarkers.length != newMarkers.length) return true;
    for (var index = 0; index < oldMarkers.length; index++) {
      final oldMarker = oldMarkers[index];
      final newMarker = newMarkers[index];
      if (oldMarker.latitude != newMarker.latitude ||
          oldMarker.longitude != newMarker.longitude) {
        return true;
      }
    }
    return false;
  }

  bool _routeChanged(List<LatLng> oldRoute, List<LatLng> newRoute) {
    if (oldRoute.length != newRoute.length) return true;
    if (oldRoute.isEmpty) return false;
    return oldRoute.first != newRoute.first || oldRoute.last != newRoute.last;
  }
}

class _MapPin extends StatelessWidget {
  const _MapPin({required this.marker});

  final LocationMapMarker marker;

  @override
  Widget build(BuildContext context) {
    final pin = Container(
      decoration: BoxDecoration(
        color: marker.color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: Icon(marker.icon, color: Colors.white, size: 24),
    );

    if (marker.onTap == null) return pin;
    return GestureDetector(onTap: marker.onTap, child: pin);
  }
}
