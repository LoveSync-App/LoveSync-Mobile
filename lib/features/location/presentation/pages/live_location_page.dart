import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';
import 'package:lovesync_mobile/features/location/data/services/route_directions_service.dart';
import 'package:lovesync_mobile/features/location/domain/entities/live_location.dart';
import 'package:lovesync_mobile/features/location/presentation/providers/location_sharing_provider.dart';
import 'package:lovesync_mobile/features/location/presentation/widgets/location_map.dart';
import 'package:provider/provider.dart';

const Color _kPartnerMarkerBlue = Color(0xFF5B8DEF);

class LiveLocationPage extends StatefulWidget {
  const LiveLocationPage({super.key});

  @override
  State<LiveLocationPage> createState() => _LiveLocationPageState();
}

class _LiveLocationPageState extends State<LiveLocationPage> {
  final RouteDirectionsService _directionsService = RouteDirectionsService();

  Position? _currentPosition;
  bool _locating = false;
  RouteDirectionsResult? _route;
  RouteTravelMode _travelMode = RouteTravelMode.driving;
  bool _isLoadingRoute = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LocationSharingProvider>().refresh();
      _locateMe();
    });
  }

  Future<void> _locateMe() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final position = await context
          .read<LocationSharingProvider>()
          .getCurrentPosition();
      if (mounted) setState(() => _currentPosition = position);
    } on LocationPermissionException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _loadDirectionsToPartner(
    LiveLocation partner, {
    RouteTravelMode? mode,
  }) async {
    final targetMode = mode ?? _travelMode;
    if (_isLoadingRoute) return;

    setState(() {
      _travelMode = targetMode;
      _isLoadingRoute = true;
    });

    try {
      final provider = context.read<LocationSharingProvider>();
      double? fromLat = provider.myLocation?.latitude ?? _currentPosition?.latitude;
      double? fromLng =
          provider.myLocation?.longitude ?? _currentPosition?.longitude;

      if (fromLat == null || fromLng == null) {
        final pos = await provider.getCurrentPosition();
        if (!mounted) return;
        _currentPosition = pos;
        fromLat = pos.latitude;
        fromLng = pos.longitude;
      }

      final result = await _directionsService.fetchRoute(
        fromLat: fromLat,
        fromLng: fromLng,
        toLat: partner.latitude,
        toLng: partner.longitude,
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
          content: Text('Không thể tính lộ trình tới người ấy.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoadingRoute = false);
    }
  }

  Future<void> _openGoogleMapsToPartner(LiveLocation partner) async {
    final provider = context.read<LocationSharingProvider>();
    final opened = await RouteDirectionsService.openExternalMaps(
      toLat: partner.latitude,
      toLng: partner.longitude,
      mode: _travelMode,
      fromLat: provider.myLocation?.latitude ?? _currentPosition?.latitude,
      fromLng: provider.myLocation?.longitude ?? _currentPosition?.longitude,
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

  Future<void> _chooseDuration() async {
    final colors = context.loveColors;
    final option = await showModalBottomSheet<_ShareDurationOption>(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => const _DurationSheet(),
    );
    if (option == null || !mounted) return;

    try {
      await context.read<LocationSharingProvider>().startSharing(
        durationMinutes: option.durationMinutes,
        untilStopped: option.untilStopped,
        initialPosition: _currentPosition,
      );
    } catch (_) {
      if (!mounted) return;
      final provider = context.read<LocationSharingProvider>();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? 'Không thể bắt đầu chia sẻ vị trí.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _stopSharing() async {
    try {
      await context.read<LocationSharingProvider>().stopSharing();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không thể dừng chia sẻ vị trí.'),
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

    return Consumer<LocationSharingProvider>(
      builder: (context, provider, _) {
        final myLocation = provider.myLocation;
        final partnerLocation = provider.partnerLocation;
        final activeRoute = partnerLocation == null ? null : _route;

        final markers = <LocationMapMarker>[
          if (myLocation != null)
            LocationMapMarker(
              latitude: myLocation.latitude,
              longitude: myLocation.longitude,
              color: colors.primaryRose,
              icon: Icons.person_rounded,
            )
          else if (_currentPosition != null)
            LocationMapMarker(
              latitude: _currentPosition!.latitude,
              longitude: _currentPosition!.longitude,
              color: colors.primaryRose,
              icon: Icons.person_rounded,
            ),
          if (partnerLocation != null)
            LocationMapMarker(
              latitude: partnerLocation.latitude,
              longitude: partnerLocation.longitude,
              color: _kPartnerMarkerBlue,
              icon: Icons.favorite_rounded,
              onTap: () {
                HapticFeedback.selectionClick();
                _loadDirectionsToPartner(partnerLocation);
              },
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
              'Vị trí trực tiếp',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: colors.ink,
              ),
            ),
            actions: [
              IconButton(
                onPressed: provider.isLoading ? null : provider.refresh,
                icon: Icon(Icons.refresh_rounded, color: colors.ink),
                tooltip: 'Làm mới',
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Divider(height: 1, color: colors.border),
            ),
          ),
          body: Stack(
            children: [
              LocationMap(
                markers: markers,
                routePoints: activeRoute?.points ?? const [],
                routeColor: _kPartnerMarkerBlue,
                isDashedRoute: activeRoute?.isFallbackStraightLine ?? false,
              ),
              Positioned(
                top: 14,
                left: 14,
                right: 14,
                child: _MapLegend(
                  hasMyLocation: myLocation != null,
                  hasPartnerLocation: partnerLocation != null,
                ),
              ),
              Positioned(
                right: 16,
                bottom: partnerLocation != null ? 286 : 224,
                child: Material(
                  color: colors.surface,
                  shape: CircleBorder(side: BorderSide(color: colors.border)),
                  elevation: isDark ? 0 : 4,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _locating ? null : _locateMe,
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Center(
                        child: _locating
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: colors.primaryRose,
                                ),
                              )
                            : Icon(
                                Icons.my_location_rounded,
                                size: 20,
                                color: colors.primaryRose,
                              ),
                      ),
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: _LiveControlPanel(
                  provider: provider,
                  myLocation: myLocation,
                  partnerLocation: partnerLocation,
                  route: activeRoute,
                  travelMode: _travelMode,
                  isLoadingRoute: _isLoadingRoute,
                  onStart: _chooseDuration,
                  onStop: _stopSharing,
                  onRequestDirections: partnerLocation == null
                      ? null
                      : () => _loadDirectionsToPartner(partnerLocation),
                  onChangeMode: partnerLocation == null
                      ? null
                      : (mode) => _loadDirectionsToPartner(
                          partnerLocation,
                          mode: mode,
                        ),
                  onOpenExternalMaps: partnerLocation == null
                      ? null
                      : () => _openGoogleMapsToPartner(partnerLocation),
                  onClearDirections: () => setState(() => _route = null),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MapLegend extends StatelessWidget {
  const _MapLegend({
    required this.hasMyLocation,
    required this.hasPartnerLocation,
  });

  final bool hasMyLocation;
  final bool hasPartnerLocation;

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: colors.surface.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: colors.border),
          boxShadow: isDark
              ? const []
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _LegendDot(
              color: colors.primaryRose,
              label: hasMyLocation ? 'Bạn (đang bật)' : 'Bạn',
              textColor: colors.ink,
            ),
            const SizedBox(width: 14),
            _LegendDot(
              color: _kPartnerMarkerBlue,
              label: hasPartnerLocation ? 'Người ấy (đang bật)' : 'Người ấy',
              textColor: colors.ink,
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.color,
    required this.label,
    required this.textColor,
  });

  final Color color;
  final String label;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
      ],
    );
  }
}

class _LiveControlPanel extends StatelessWidget {
  const _LiveControlPanel({
    required this.provider,
    required this.myLocation,
    required this.partnerLocation,
    required this.route,
    required this.travelMode,
    required this.isLoadingRoute,
    required this.onStart,
    required this.onStop,
    required this.onRequestDirections,
    required this.onChangeMode,
    required this.onOpenExternalMaps,
    required this.onClearDirections,
  });

  final LocationSharingProvider provider;
  final LiveLocation? myLocation;
  final LiveLocation? partnerLocation;
  final RouteDirectionsResult? route;
  final RouteTravelMode travelMode;
  final bool isLoadingRoute;
  final VoidCallback onStart;
  final VoidCallback onStop;
  final VoidCallback? onRequestDirections;
  final ValueChanged<RouteTravelMode>? onChangeMode;
  final VoidCallback? onOpenExternalMaps;
  final VoidCallback onClearDirections;

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSharing = myLocation != null;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 18,
                  offset: const Offset(0, -5),
                ),
              ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: isSharing
                          ? colors.successSage.withValues(
                              alpha: isDark ? 0.2 : 0.14,
                            )
                          : colors.primaryRoseSoft,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      isSharing
                          ? Icons.sensors_rounded
                          : Icons.near_me_rounded,
                      color: isSharing
                          ? colors.successSage
                          : colors.primaryRose,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isSharing
                              ? 'Bạn đang chia sẻ vị trí'
                              : 'Chia sẻ hành trình của bạn',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: colors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isSharing
                              ? provider.shareUntilStopped
                                    ? 'Tiếp tục chia sẻ đến khi bạn tự tắt.'
                                    : _expiryLabel(myLocation!.sharingExpiresAt)
                              : partnerLocation != null
                              ? 'Người ấy đang chia sẻ vị trí. Chạm ghim xanh để chỉ đường.'
                              : 'Chỉ người ấy xem được. Không lưu hành trình.',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (partnerLocation != null) ...[
                const SizedBox(height: 12),
                if (route != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.surfaceWarm,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: colors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _ModeMiniChip(
                              icon: Icons.directions_car_rounded,
                              label: RouteTravelMode.driving.label,
                              selected: travelMode == RouteTravelMode.driving,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                onChangeMode?.call(RouteTravelMode.driving);
                              },
                            ),
                            const SizedBox(width: 6),
                            _ModeMiniChip(
                              icon: Icons.directions_walk_rounded,
                              label: RouteTravelMode.walking.label,
                              selected: travelMode == RouteTravelMode.walking,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                onChangeMode?.call(RouteTravelMode.walking);
                              },
                            ),
                            const Spacer(),
                            Text(
                              '${route!.formattedDistance} · ${route!.formattedDuration}',
                              style: textTheme.labelSmall?.copyWith(
                                color: _kPartnerMarkerBlue,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 4),
                            GestureDetector(
                              onTap: onClearDirections,
                              child: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: colors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          height: 40,
                          child: FilledButton.icon(
                            onPressed: onOpenExternalMaps,
                            style: FilledButton.styleFrom(
                              backgroundColor: _kPartnerMarkerBlue,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            icon: const Icon(Icons.map_rounded, size: 17),
                            label: const Text(
                              'Mở Google Maps dẫn đường',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: OutlinedButton.icon(
                      onPressed: isLoadingRoute ? null : onRequestDirections,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _kPartnerMarkerBlue,
                        backgroundColor: _kPartnerMarkerBlue.withValues(
                          alpha: isDark ? 0.14 : 0.08,
                        ),
                        side: BorderSide(
                          color: _kPartnerMarkerBlue.withValues(alpha: 0.45),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      icon: isLoadingRoute
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: _kPartnerMarkerBlue,
                              ),
                            )
                          : const Icon(Icons.directions_rounded, size: 19),
                      label: Text(
                        isLoadingRoute
                            ? 'Đang tìm đường...'
                            : 'Chỉ đường tới người ấy',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 12),
              if (isSharing)
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: provider.isLoading ? null : onStop,
                    icon: const Icon(Icons.stop_circle_outlined, size: 20),
                    label: const Text(
                      'Dừng chia sẻ',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.dangerCrimson,
                      side: BorderSide(
                        color: colors.dangerCrimson,
                        width: 1.4,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                )
              else
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: provider.isLoading ? null : colors.loveGradient,
                    color: provider.isLoading ? colors.surfaceWarm : null,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: isDark || provider.isLoading
                        ? const []
                        : [
                            BoxShadow(
                              color: colors.primaryRose.withValues(alpha: 0.28),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: provider.isLoading ? null : onStart,
                      child: SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (provider.isLoading)
                                const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              else
                                const Icon(
                                  Icons.near_me_rounded,
                                  color: Colors.white,
                                  size: 19,
                                ),
                              const SizedBox(width: 8),
                              const Text(
                                'Bắt đầu chia sẻ trực tiếp',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _expiryLabel(DateTime? expiresAt) {
    if (expiresAt == null) return 'Phiên chia sẻ đang hoạt động.';
    return 'Tự động dừng lúc ${DateFormat('HH:mm').format(expiresAt)}.';
  }
}

class _ModeMiniChip extends StatelessWidget {
  const _ModeMiniChip({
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
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: selected
                ? _kPartnerMarkerBlue.withValues(alpha: 0.16)
                : colors.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? _kPartnerMarkerBlue : colors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 13,
                color: selected ? _kPartnerMarkerBlue : colors.inkMuted,
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? _kPartnerMarkerBlue : colors.inkMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DurationSheet extends StatelessWidget {
  const _DurationSheet();

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;
    const options = [
      _ShareDurationOption(15, '15 phút'),
      _ShareDurationOption(60, '1 giờ'),
      _ShareDurationOption(480, '8 giờ'),
      _ShareDurationOption(1440, '24 giờ'),
      _ShareDurationOption(1440, 'Đến khi bạn tắt', untilStopped: true),
    ];

    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Chia sẻ trong bao lâu?',
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colors.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Bạn có thể dừng bất cứ lúc nào.',
                style: textTheme.bodySmall?.copyWith(color: colors.inkMuted),
              ),
              const SizedBox(height: 16),
              for (var i = 0; i < options.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 2,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  tileColor: colors.surfaceWarm,
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.primaryRoseSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      options[i].untilStopped
                          ? Icons.all_inclusive_rounded
                          : Icons.schedule_rounded,
                      color: colors.primaryRose,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    options[i].label,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: colors.ink,
                    ),
                  ),
                  subtitle: options[i].untilStopped
                      ? Text(
                          'Chỉ dừng khi bạn chủ động tắt chia sẻ',
                          style: TextStyle(
                            color: colors.inkMuted,
                            fontSize: 12,
                          ),
                        )
                      : null,
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: colors.inkMuted,
                  ),
                  onTap: () => Navigator.of(context).pop(options[i]),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ShareDurationOption {
  const _ShareDurationOption(
    this.durationMinutes,
    this.label, {
    this.untilStopped = false,
  });

  final int durationMinutes;
  final String label;
  final bool untilStopped;
}
