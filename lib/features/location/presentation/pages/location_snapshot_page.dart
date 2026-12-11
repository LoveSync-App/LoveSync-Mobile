import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';
import 'package:lovesync_mobile/features/location/data/services/route_directions_service.dart';
import 'package:lovesync_mobile/features/location/presentation/providers/location_sharing_provider.dart';
import 'package:lovesync_mobile/features/location/presentation/widgets/location_map.dart';
import 'package:provider/provider.dart';

const Color _kOriginMarkerBlue = Color(0xFF5B8DEF);

class LocationSnapshotPage extends StatefulWidget {
  const LocationSnapshotPage({
    super.key,
    required this.latitude,
    required this.longitude,
    this.address,
    this.label,
  });

  final double latitude;
  final double longitude;
  final String? address;
  final String? label;

  @override
  State<LocationSnapshotPage> createState() => _LocationSnapshotPageState();
}

class _LocationSnapshotPageState extends State<LocationSnapshotPage> {
  final RouteDirectionsService _directionsService = RouteDirectionsService();

  Position? _myPosition;
  RouteDirectionsResult? _route;
  RouteTravelMode _travelMode = RouteTravelMode.driving;
  bool _isLoadingRoute = false;

  Future<void> _startDirections({RouteTravelMode? mode}) async {
    final targetMode = mode ?? _travelMode;
    if (_isLoadingRoute) return;

    setState(() {
      _travelMode = targetMode;
      _isLoadingRoute = true;
    });

    try {
      var origin = _myPosition;
      if (origin == null) {
        origin = await context
            .read<LocationSharingProvider>()
            .getCurrentPosition();
        if (!mounted) return;
        _myPosition = origin;
      }

      final result = await _directionsService.fetchRoute(
        fromLat: origin.latitude,
        fromLng: origin.longitude,
        toLat: widget.latitude,
        toLng: widget.longitude,
        mode: targetMode,
      );
      if (!mounted) return;
      setState(() => _route = result);
    } on LocationPermissionException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không thể lấy vị trí của bạn để chỉ đường.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoadingRoute = false);
    }
  }

  Future<void> _openGoogleMaps() async {
    final opened = await RouteDirectionsService.openExternalMaps(
      toLat: widget.latitude,
      toLng: widget.longitude,
      mode: _travelMode,
      fromLat: _myPosition?.latitude,
      fromLng: _myPosition?.longitude,
    );
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không tìm thấy ứng dụng bản đồ trên thiết bị.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final route = _route;

    final markers = <LocationMapMarker>[
      LocationMapMarker(
        latitude: widget.latitude,
        longitude: widget.longitude,
        color: colors.primaryRose,
        icon: Icons.favorite_rounded,
      ),
      if (_myPosition != null && route != null)
        LocationMapMarker(
          latitude: _myPosition!.latitude,
          longitude: _myPosition!.longitude,
          color: _kOriginMarkerBlue,
          icon: Icons.my_location_rounded,
        ),
    ];

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(Icons.arrow_back_rounded, color: colors.ink),
        ),
        title: Text(
          widget.label?.trim().isNotEmpty == true
              ? widget.label!
              : 'Vị trí đã chia sẻ',
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: colors.ink,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: colors.border),
        ),
      ),
      body: Stack(
        children: [
          LocationMap(
            markers: markers,
            routePoints: route?.points ?? const [],
            routeColor: colors.primaryRose,
            isDashedRoute: route?.isFallbackStraightLine ?? false,
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SafeArea(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: colors.border),
                  boxShadow: isDark
                      ? const []
                      : [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: colors.primaryRoseSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.location_on_rounded,
                            color: colors.primaryRose,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                widget.address?.trim().isNotEmpty == true
                                    ? widget.address!
                                    : 'Vị trí đã chia sẻ',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: colors.ink,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${widget.latitude.toStringAsFixed(6)}, '
                                '${widget.longitude.toStringAsFixed(6)}',
                                style: textTheme.bodySmall?.copyWith(
                                  color: colors.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (route != null)
                          IconButton(
                            onPressed: () => setState(() => _route = null),
                            icon: Icon(
                              Icons.close_rounded,
                              size: 20,
                              color: colors.inkMuted,
                            ),
                            tooltip: 'Đóng lộ trình',
                          ),
                      ],
                    ),
                    if (route != null) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _TravelModeChip(
                            icon: Icons.directions_car_rounded,
                            label: RouteTravelMode.driving.label,
                            selected: _travelMode == RouteTravelMode.driving,
                            onTap: () {
                              if (_travelMode != RouteTravelMode.driving) {
                                HapticFeedback.selectionClick();
                                _startDirections(mode: RouteTravelMode.driving);
                              }
                            },
                          ),
                          const SizedBox(width: 8),
                          _TravelModeChip(
                            icon: Icons.directions_walk_rounded,
                            label: RouteTravelMode.walking.label,
                            selected: _travelMode == RouteTravelMode.walking,
                            onTap: () {
                              if (_travelMode != RouteTravelMode.walking) {
                                HapticFeedback.selectionClick();
                                _startDirections(mode: RouteTravelMode.walking);
                              }
                            },
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: colors.primaryRoseSoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${route.formattedDistance} · ${route.formattedDuration}',
                              style: textTheme.labelSmall?.copyWith(
                                color: colors.primaryRose,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (route.isFallbackStraightLine) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Đang hiển thị khoảng cách ước tính. Mở Google Maps để xem đường chi tiết.',
                          style: textTheme.labelSmall?.copyWith(
                            color: colors.inkMuted,
                          ),
                        ),
                      ],
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: _isLoadingRoute
                                  ? null
                                  : colors.loveGradient,
                              color: _isLoadingRoute
                                  ? colors.surfaceWarm
                                  : null,
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: isDark || _isLoadingRoute
                                  ? const []
                                  : [
                                      BoxShadow(
                                        color: colors.primaryRose.withValues(
                                          alpha: 0.26,
                                        ),
                                        blurRadius: 14,
                                        offset: const Offset(0, 5),
                                      ),
                                    ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: _isLoadingRoute
                                    ? null
                                    : (route == null
                                          ? () => _startDirections()
                                          : _openGoogleMaps),
                                child: SizedBox(
                                  height: 46,
                                  child: Center(
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (_isLoadingRoute)
                                          SizedBox(
                                            width: 17,
                                            height: 17,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: colors.primaryRose,
                                            ),
                                          )
                                        else
                                          Icon(
                                            route == null
                                                ? Icons.directions_rounded
                                                : Icons.map_rounded,
                                            color: Colors.white,
                                            size: 19,
                                          ),
                                        const SizedBox(width: 7),
                                        Text(
                                          _isLoadingRoute
                                              ? 'Đang tìm đường...'
                                              : route == null
                                              ? 'Chỉ đường'
                                              : 'Mở Google Maps',
                                          style: TextStyle(
                                            color: _isLoadingRoute
                                                ? colors.inkMuted
                                                : Colors.white,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (route == null) ...[
                          const SizedBox(width: 10),
                          Material(
                            color: colors.surfaceWarm,
                            borderRadius: BorderRadius.circular(999),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: _openGoogleMaps,
                              child: Container(
                                height: 46,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: colors.border),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.open_in_new_rounded,
                                      size: 17,
                                      color: colors.primaryRose,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Maps',
                                      style: TextStyle(
                                        color: colors.ink,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TravelModeChip extends StatelessWidget {
  const _TravelModeChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? colors.primaryRoseSoft : colors.surfaceWarm,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? colors.primaryRose : colors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14,
                color: selected ? colors.primaryRose : colors.inkMuted,
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? colors.primaryRose : colors.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
