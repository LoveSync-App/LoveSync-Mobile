import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:lovesync_mobile/core/constants/api_constants.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';
import 'package:lovesync_mobile/features/call/domain/entities/call_session.dart';
import 'package:lovesync_mobile/features/call/presentation/providers/call_provider.dart';
import 'package:provider/provider.dart';

class CallOverlay extends StatefulWidget {
  const CallOverlay({super.key, required this.child});

  final Widget child;

  @override
  State<CallOverlay> createState() => _CallOverlayState();
}

class _CallOverlayState extends State<CallOverlay> {
  Room? _room;
  String? _roomKey;
  String? _lastAttemptedRoomKey;
  bool _isConnectingMedia = false;
  int _connectGeneration = 0;
  bool _isMicrophoneEnabled = true;
  bool _isSpeakerEnabled = false;
  bool _isCameraEnabled = true;
  bool _isUsingFrontCamera = true;
  String? _mediaError;
  Timer? _durationTimer;
  final ValueNotifier<Duration> _durationNotifier = ValueNotifier<Duration>(
    Duration.zero,
  );

  @override
  void dispose() {
    _connectGeneration++;
    _durationTimer?.cancel();
    _durationNotifier.dispose();
    unawaited(_disposeRoom());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final callProvider = context.watch<CallProvider>();
    _synchronizeMedia(callProvider);
    _synchronizeTimer(callProvider.phase);

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Stack(
        children: [
          widget.child,
          if (callProvider.isVisible)
            Positioned.fill(child: _buildCallScreen(callProvider)),
        ],
      ),
    );
  }

  void _synchronizeMedia(CallProvider provider) {
    if (!provider.isVisible) {
      _connectGeneration++;
      _lastAttemptedRoomKey = null;
      if (_room != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          unawaited(_disposeRoom());
        });
      }
      return;
    }

    final credentials = provider.credentials;
    final callId = provider.activeCall?.id;
    if (credentials == null || callId == null) return;
    final isVideo = provider.activeCall?.type == 'video';
    final nextKey = '$callId:${credentials.participantToken}:$isVideo';
    if (_roomKey == nextKey ||
        _lastAttemptedRoomKey == nextKey ||
        _isConnectingMedia) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_connectRoom(nextKey, credentials, isVideo: isVideo));
    });
  }

  void _synchronizeTimer(CallPhase phase) {
    if (phase == CallPhase.ongoing && _durationTimer == null) {
      _durationNotifier.value = Duration.zero;
      _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) {
          _durationNotifier.value += const Duration(seconds: 1);
        }
      });
    } else if (phase != CallPhase.ongoing && _durationTimer != null) {
      _durationTimer?.cancel();
      _durationTimer = null;
      _durationNotifier.value = Duration.zero;
    }
  }

  bool _isStaleGeneration(int generation) =>
      !mounted || generation != _connectGeneration;

  Future<void> _abortRoom(Room room) async {
    room.removeListener(_onRoomChanged);
    try {
      await room.localParticipant?.setMicrophoneEnabled(false);
      await room.localParticipant?.setCameraEnabled(false);
    } catch (_) {}
    try {
      await room.disconnect();
    } catch (_) {}
    try {
      await room.dispose();
    } catch (_) {}
    if (_room == room) {
      _room = null;
      _roomKey = null;
    }
  }

  Future<void> _connectRoom(
    String roomKey,
    LiveKitCredentials credentials, {
    required bool isVideo,
  }) async {
    if (_isConnectingMedia || _roomKey == roomKey) return;
    final generation = ++_connectGeneration;
    _lastAttemptedRoomKey = roomKey;
    _isConnectingMedia = true;
    _mediaError = null;
    if (mounted) setState(() {});

    await _disposeRoom();
    if (_isStaleGeneration(generation)) {
      _isConnectingMedia = false;
      return;
    }

    final room = Room(
      roomOptions: const RoomOptions(adaptiveStream: true, dynacast: true),
    );
    room.addListener(_onRoomChanged);
    _room = room;
    try {
      await room.prepareConnection(
        credentials.serverUrl,
        credentials.participantToken,
      );
      if (_isStaleGeneration(generation)) {
        await _abortRoom(room);
        return;
      }
      await room.connect(credentials.serverUrl, credentials.participantToken);
      if (_isStaleGeneration(generation)) {
        await _abortRoom(room);
        return;
      }
      await room.localParticipant?.setMicrophoneEnabled(true);
      if (_isStaleGeneration(generation)) {
        await _abortRoom(room);
        return;
      }
      if (isVideo) {
        try {
          await room.localParticipant?.setCameraEnabled(
            true,
            cameraCaptureOptions: const CameraCaptureOptions(
              cameraPosition: CameraPosition.front,
            ),
          );
          if (_isStaleGeneration(generation)) {
            await _abortRoom(room);
            return;
          }
          _isCameraEnabled = true;
        } catch (_) {
          _isCameraEnabled = false;
          _mediaError =
              'Không mở được camera. Hãy kiểm tra quyền camera trong cài đặt.';
        }
      }
      final speakerEnabled = isVideo || _isSpeakerEnabled;
      await room.setSpeakerOn(speakerEnabled);
      if (_isStaleGeneration(generation)) {
        await _abortRoom(room);
        return;
      }
      _roomKey = roomKey;
      _isMicrophoneEnabled = true;
      _isSpeakerEnabled = speakerEnabled;
      if (!isVideo) _isCameraEnabled = false;
      _isUsingFrontCamera = true;
    } catch (_) {
      _mediaError = isVideo
          ? 'Không thể kết nối camera hoặc âm thanh. Vui lòng thử lại.'
          : 'Không thể kết nối âm thanh. Vui lòng thử lại.';
      await _abortRoom(room);
    } finally {
      _isConnectingMedia = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _toggleMicrophone() async {
    final participant = _room?.localParticipant;
    if (participant == null) return;
    final nextValue = !_isMicrophoneEnabled;
    await participant.setMicrophoneEnabled(nextValue);
    if (mounted) setState(() => _isMicrophoneEnabled = nextValue);
  }

  Future<void> _toggleSpeaker() async {
    final room = _room;
    if (room == null) return;
    final nextValue = !_isSpeakerEnabled;
    await room.setSpeakerOn(nextValue);
    if (mounted) setState(() => _isSpeakerEnabled = nextValue);
  }

  Future<void> _toggleCamera() async {
    final participant = _room?.localParticipant;
    if (participant == null) return;
    final nextValue = !_isCameraEnabled;
    await participant.setCameraEnabled(
      nextValue,
      cameraCaptureOptions: CameraCaptureOptions(
        cameraPosition: _isUsingFrontCamera
            ? CameraPosition.front
            : CameraPosition.back,
      ),
    );
    if (mounted) setState(() => _isCameraEnabled = nextValue);
  }

  Future<void> _switchCamera() async {
    final participant = _room?.localParticipant;
    if (participant == null || !_isCameraEnabled) return;
    final publication = participant.getTrackPublicationBySource(
      TrackSource.camera,
    );
    final track = publication?.track;
    if (track is! LocalVideoTrack) return;

    final nextPosition = _isUsingFrontCamera
        ? CameraPosition.back
        : CameraPosition.front;
    await track.setCameraPosition(nextPosition);
    if (mounted) setState(() => _isUsingFrontCamera = !_isUsingFrontCamera);
  }

  void _onRoomChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _disposeRoom() async {
    final room = _room;
    _room = null;
    _roomKey = null;
    if (room == null) return;
    room.removeListener(_onRoomChanged);
    try {
      await room.disconnect();
    } finally {
      await room.dispose();
    }
  }

  Widget _buildCallScreen(CallProvider provider) {
    if (provider.activeCall?.type == 'video') {
      return _buildVideoCallScreen(provider);
    }

    final colors = context.loveColors;
    final isIncoming = provider.phase == CallPhase.incoming;
    final isOngoing = provider.phase == CallPhase.ongoing;
    final isRinging =
        provider.phase == CallPhase.incoming ||
        provider.phase == CallPhase.outgoing ||
        provider.phase == CallPhase.starting;
    final partnerName = provider.partnerName.trim().isEmpty
        ? 'Người ấy'
        : provider.partnerName.trim();
    final resolvedAvatar = ApiConstants.resolveMediaUrl(provider.partnerAvatar);

    return PopScope(
      canPop: false,
      child: Material(
        color: const Color(0xFF170F16),
        child: Stack(
          children: [
            // Romantic deep berry gradient canvas
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF341628),
                      Color(0xFF1A0F18),
                      Color(0xFF120911),
                    ],
                  ),
                ),
              ),
            ),
            // Soft radial rose aura behind avatar
            Positioned(
              top: 110,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  width: 300,
                  height: 300,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        colors.primaryRose.withValues(alpha: 0.28),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
                child: Column(
                  children: [
                    // Top status pill
                    _CallGlassPill(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: isOngoing
                                  ? colors.successSage
                                  : colors.primaryRose,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _statusLabel(provider.phase),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 13,
                            color: Colors.white.withValues(alpha: 0.65),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(flex: 2),
                    _PulsingCallAvatar(
                      avatarUrl: resolvedAvatar,
                      displayName: partnerName,
                      pulsing: isRinging,
                      accentColor: colors.primaryRose,
                      radius: 62,
                    ),
                    const SizedBox(height: 28),
                    Text(
                      partnerName,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ValueListenableBuilder<Duration>(
                      valueListenable: _durationNotifier,
                      builder: (_, duration, _) => Text(
                        isOngoing
                            ? _formatDuration(duration)
                            : 'Cuộc gọi thoại LoveSync',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.72),
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    if (_isConnectingMedia) ...[
                      const SizedBox(height: 20),
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: colors.primaryRose,
                        ),
                      ),
                    ],
                    if (_mediaError != null ||
                        provider.errorMessage != null) ...[
                      const SizedBox(height: 18),
                      _CallErrorBanner(
                        message: _mediaError ?? provider.errorMessage!,
                      ),
                    ],
                    const Spacer(flex: 3),
                    if (isIncoming)
                      _IncomingCallControls(
                        isVideo: false,
                        onReject: provider.rejectIncomingCall,
                        onAccept: provider.acceptIncomingCall,
                      )
                    else
                      _CallGlassDock(
                        children: [
                          _DockActionButton(
                            icon: _isMicrophoneEnabled
                                ? Icons.mic_rounded
                                : Icons.mic_off_rounded,
                            label: _isMicrophoneEnabled ? 'Mic' : 'Đã tắt',
                            active: !_isMicrophoneEnabled,
                            activeColor: colors.primaryRose,
                            onPressed: _room == null ? null : _toggleMicrophone,
                          ),
                          _DockActionButton(
                            icon: _isSpeakerEnabled
                                ? Icons.volume_up_rounded
                                : Icons.volume_down_rounded,
                            label: 'Loa ngoài',
                            active: _isSpeakerEnabled,
                            activeColor: colors.primaryRose,
                            onPressed: _room == null ? null : _toggleSpeaker,
                          ),
                          _DockActionButton(
                            icon: Icons.call_end_rounded,
                            label: provider.phase == CallPhase.outgoing
                                ? 'Hủy'
                                : 'Kết thúc',
                            solidColor: const Color(0xFFE53955),
                            onPressed: provider.hangUp,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoCallScreen(CallProvider provider) {
    final colors = context.loveColors;
    final isIncoming = provider.phase == CallPhase.incoming;
    final isOngoing = provider.phase == CallPhase.ongoing;
    final isRinging =
        provider.phase == CallPhase.incoming ||
        provider.phase == CallPhase.outgoing ||
        provider.phase == CallPhase.starting;
    final partnerName = provider.partnerName.trim().isEmpty
        ? 'Người ấy'
        : provider.partnerName.trim();
    final resolvedAvatar = ApiConstants.resolveMediaUrl(provider.partnerAvatar);
    final remoteTrack = _remoteCameraTrack();
    final localTrack = _localCameraTrack();

    return PopScope(
      canPop: false,
      child: Material(
        color: const Color(0xFF140B13),
        child: Stack(
          children: [
            Positioned.fill(
              child: remoteTrack == null
                  ? const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0xFF341628),
                            Color(0xFF1A0F18),
                            Color(0xFF120911),
                          ],
                        ),
                      ),
                    )
                  : VideoTrackRenderer(remoteTrack, fit: VideoViewFit.cover),
            ),
            // Subtle top & bottom gradient scrims for crisp readability
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.52),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.68),
                    ],
                    stops: const [0, 0.42, 1],
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  children: [
                    // Top floating partner & timer pill
                    _CallGlassPill(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 9,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: isOngoing
                                  ? colors.successSage
                                  : colors.primaryRose,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              partnerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ValueListenableBuilder<Duration>(
                            valueListenable: _durationNotifier,
                            builder: (_, duration, _) => Text(
                              isOngoing
                                  ? _formatDuration(duration)
                                  : _statusLabel(provider.phase),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (remoteTrack == null) ...[
                      const Spacer(),
                      _PulsingCallAvatar(
                        avatarUrl: resolvedAvatar,
                        displayName: partnerName,
                        pulsing: isRinging,
                        accentColor: colors.primaryRose,
                        radius: 56,
                      ),
                      const SizedBox(height: 18),
                      Text(
                        isIncoming
                            ? 'Cuộc gọi video đến'
                            : 'Đang chờ người ấy bật camera…',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const Spacer(),
                    if (_isConnectingMedia)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: colors.primaryRose,
                          ),
                        ),
                      ),
                    if (_mediaError != null || provider.errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _CallErrorBanner(
                          message: _mediaError ?? provider.errorMessage!,
                        ),
                      ),
                    if (isIncoming)
                      _IncomingCallControls(
                        isVideo: true,
                        onReject: provider.rejectIncomingCall,
                        onAccept: provider.acceptIncomingCall,
                      )
                    else
                      _CallGlassDock(
                        children: [
                          _DockActionButton(
                            icon: _isMicrophoneEnabled
                                ? Icons.mic_rounded
                                : Icons.mic_off_rounded,
                            label: _isMicrophoneEnabled ? 'Mic' : 'Tắt mic',
                            active: !_isMicrophoneEnabled,
                            activeColor: colors.primaryRose,
                            onPressed: _room == null ? null : _toggleMicrophone,
                          ),
                          _DockActionButton(
                            icon: _isCameraEnabled
                                ? Icons.videocam_rounded
                                : Icons.videocam_off_rounded,
                            label: _isCameraEnabled ? 'Camera' : 'Tắt cam',
                            active: !_isCameraEnabled,
                            activeColor: colors.primaryRose,
                            onPressed: _room == null ? null : _toggleCamera,
                          ),
                          _DockActionButton(
                            icon: Icons.cameraswitch_rounded,
                            label: 'Đổi cam',
                            onPressed: _room == null || !_isCameraEnabled
                                ? null
                                : _switchCamera,
                          ),
                          _DockActionButton(
                            icon: Icons.call_end_rounded,
                            label: provider.phase == CallPhase.outgoing
                                ? 'Hủy'
                                : 'Kết thúc',
                            solidColor: const Color(0xFFE53955),
                            onPressed: provider.hangUp,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            if (localTrack != null && !isIncoming)
              SafeArea(
                child: Align(
                  alignment: Alignment.topRight,
                  child: GestureDetector(
                    onTap: _switchCamera,
                    child: Container(
                      width: 108,
                      height: 152,
                      margin: const EdgeInsets.only(top: 72, right: 16),
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.45),
                          width: 1.8,
                        ),
                      ),
                      child: VideoTrackRenderer(
                        localTrack,
                        fit: VideoViewFit.cover,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  VideoTrack? _remoteCameraTrack() {
    final room = _room;
    if (room == null) return null;

    for (final participant in room.remoteParticipants.values) {
      final publication = participant.getTrackPublicationBySource(
        TrackSource.camera,
      );
      final track = publication?.track;
      if (publication != null && !publication.muted && track is VideoTrack) {
        return track as VideoTrack;
      }
    }
    return null;
  }

  VideoTrack? _localCameraTrack() {
    if (!_isCameraEnabled) return null;
    final publication = _room?.localParticipant?.getTrackPublicationBySource(
      TrackSource.camera,
    );
    final track = publication?.track;
    return track is VideoTrack ? track as VideoTrack : null;
  }

  String _statusLabel(CallPhase phase) {
    return switch (phase) {
      CallPhase.starting => 'Đang tạo cuộc gọi…',
      CallPhase.incoming => 'Cuộc gọi đến',
      CallPhase.outgoing => 'Đang đổ chuông…',
      CallPhase.ongoing => 'Đã kết nối',
      CallPhase.ending => 'Đang kết thúc…',
      CallPhase.idle => '',
    };
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    final hours = duration.inHours;
    return hours > 0
        ? '${hours.toString().padLeft(2, '0')}:$minutes:$seconds'
        : '$minutes:$seconds';
  }
}

class _CallGlassPill extends StatelessWidget {
  const _CallGlassPill({
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.18),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _CallErrorBanner extends StatelessWidget {
  const _CallErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFE53955).withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFFF9AA9).withValues(alpha: 0.4),
        ),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Color(0xFFFFD1D8),
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _PulsingCallAvatar extends StatefulWidget {
  const _PulsingCallAvatar({
    required this.avatarUrl,
    required this.displayName,
    required this.pulsing,
    required this.accentColor,
    required this.radius,
  });

  final String avatarUrl;
  final String displayName;
  final bool pulsing;
  final Color accentColor;
  final double radius;

  @override
  State<_PulsingCallAvatar> createState() => _PulsingCallAvatarState();
}

class _PulsingCallAvatarState extends State<_PulsingCallAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    if (widget.pulsing) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant _PulsingCallAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pulsing && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.pulsing && _controller.isAnimating) {
      _controller.stop();
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.radius * 2 + 44;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (widget.pulsing)
            AnimatedBuilder(
              animation: _controller,
              builder: (_, _) {
                final t = _controller.value;
                return Container(
                  width: widget.radius * 2 + (44 * t),
                  height: widget.radius * 2 + (44 * t),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: widget.accentColor.withValues(
                        alpha: (1 - t) * 0.65,
                      ),
                      width: 2.2,
                    ),
                  ),
                );
              },
            ),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.35),
                width: 2,
              ),
            ),
            child: CircleAvatar(
              radius: widget.radius,
              backgroundColor: widget.accentColor.withValues(alpha: 0.25),
              backgroundImage: widget.avatarUrl.isEmpty
                  ? null
                  : NetworkImage(widget.avatarUrl),
              child: widget.avatarUrl.isEmpty
                  ? Text(
                      widget.displayName.characters.first.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 42,
                        fontWeight: FontWeight.w800,
                      ),
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _CallGlassDock extends StatelessWidget {
  const _CallGlassDock({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.18),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: children,
          ),
        ),
      ),
    );
  }
}

class _IncomingCallControls extends StatelessWidget {
  const _IncomingCallControls({
    required this.isVideo,
    required this.onReject,
    required this.onAccept,
  });

  final bool isVideo;
  final Future<void> Function() onReject;
  final Future<void> Function() onAccept;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _DockActionButton(
          icon: Icons.call_end_rounded,
          label: 'Từ chối',
          solidColor: const Color(0xFFE53955),
          buttonSize: 66,
          onPressed: onReject,
        ),
        _DockActionButton(
          icon: isVideo ? Icons.videocam_rounded : Icons.call_rounded,
          label: 'Trả lời',
          solidColor: const Color(0xFF2EAD74),
          buttonSize: 66,
          onPressed: onAccept,
        ),
      ],
    );
  }
}

class _DockActionButton extends StatelessWidget {
  const _DockActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.active = false,
    this.activeColor,
    this.solidColor,
    this.buttonSize = 56,
  });

  final IconData icon;
  final String label;
  final Future<void> Function()? onPressed;
  final bool active;
  final Color? activeColor;
  final Color? solidColor;
  final double buttonSize;

  @override
  Widget build(BuildContext context) {
    final bgColor = solidColor != null
        ? solidColor!
        : active
        ? (activeColor ?? const Color(0xFFEC3B76))
        : Colors.white.withValues(alpha: 0.16);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: onPressed == null
              ? Colors.white.withValues(alpha: 0.08)
              : bgColor,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed == null
                ? null
                : () async {
                    HapticFeedback.selectionClick();
                    try {
                      await onPressed!();
                    } catch (_) {
                      // The provider exposes an error message in the call UI.
                    }
                  },
            child: SizedBox(
              width: buttonSize,
              height: buttonSize,
              child: Icon(
                icon,
                color: onPressed == null
                    ? Colors.white.withValues(alpha: 0.4)
                    : Colors.white,
                size: buttonSize >= 64 ? 28 : 24,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.88),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
