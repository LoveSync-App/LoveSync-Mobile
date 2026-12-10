import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lovesync_mobile/app_routes.dart';
import 'package:lovesync_mobile/core/constants/api_constants.dart';
import 'package:lovesync_mobile/core/network/dio_client.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';
import 'package:lovesync_mobile/features/location/presentation/widgets/location_map.dart';
import 'package:lovesync_mobile/features/message/domain/entities/chat_message.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.showPartnerAvatar,
    required this.partnerAvatar,
  });

  final ChatMessage message;
  final bool showPartnerAvatar;
  final String partnerAvatar;

  @override
  Widget build(BuildContext context) {
    if (message.type == ChatMessageType.call) {
      return _CallTimelineCard(message: message);
    }
    if (message.type == ChatMessageType.location) {
      return _LocationTimelineCard(message: message);
    }

    final colors = context.loveColors;
    final textColor = message.isMine ? Colors.white : colors.ink;
    final timeColor = message.isMine
        ? Colors.white.withValues(alpha: 0.82)
        : colors.inkMuted;

    return Row(
      mainAxisAlignment: message.isMine
          ? MainAxisAlignment.end
          : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (!message.isMine) ...[
          SizedBox(
            width: 32,
            child: showPartnerAvatar
                ? CircleAvatar(
                    radius: 14,
                    backgroundColor: colors.primaryRoseSoft,
                    backgroundImage:
                        ApiConstants.resolveMediaUrl(partnerAvatar).isEmpty
                        ? null
                        : NetworkImage(
                            ApiConstants.resolveMediaUrl(partnerAvatar),
                          ),
                    child: ApiConstants.resolveMediaUrl(partnerAvatar).isEmpty
                        ? Icon(
                            Icons.person_rounded,
                            size: 16,
                            color: colors.primaryRose,
                          )
                        : null,
                  )
                : null,
          ),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 280),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: message.isMine ? null : colors.surfaceWarm,
              gradient: message.isMine ? colors.loveGradient : null,
              border: message.isMine
                  ? null
                  : Border.all(color: colors.border, width: 1),
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft: Radius.circular(message.isMine ? 18 : 6),
                bottomRight: Radius.circular(message.isMine ? 6 : 18),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (message.attachments.isNotEmpty) ...[
                  ...message.attachments.map(
                    (url) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _AttachmentPreview(
                        url: url,
                        type: message.type,
                        isMine: message.isMine,
                      ),
                    ),
                  ),
                ],
                if (message.text.isNotEmpty) ...[
                  Text(
                    message.text,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.35,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                Text(
                  DateFormat('HH:mm').format(message.sentAt),
                  style: TextStyle(fontSize: 10, color: timeColor),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CallTimelineCard extends StatelessWidget {
  const _CallTimelineCard({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final payload = message.payload;
    final callType = payload['callType']?.toString().toLowerCase();
    final result =
        payload['result']?.toString().toLowerCase() ??
        payload['status']?.toString().toLowerCase() ??
        '';
    final duration = _readInt(payload['durationSeconds']);
    final isVideo = callType == 'video';
    final isFailed = {'missed', 'rejected', 'canceled'}.contains(result);
    final color = isFailed
        ? colors.dangerCrimson
        : result == 'completed'
        ? colors.successSage
        : colors.primaryRose;

    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 310),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.border),
          boxShadow: isDark
              ? const []
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: isDark ? 0.2 : 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isVideo ? Icons.videocam_rounded : Icons.call_rounded,
                color: color,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message.isMine
                        ? (isVideo ? 'Bạn đã gọi video' : 'Bạn đã gọi thoại')
                        : (isVideo ? 'Cuộc gọi video đến' : 'Cuộc gọi đến'),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: colors.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _callResultLabel(result, duration),
                    style: TextStyle(
                      color: color,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              DateFormat('HH:mm').format(message.sentAt),
              style: TextStyle(fontSize: 10, color: colors.inkMuted),
            ),
          ],
        ),
      ),
    );
  }

  static String _callResultLabel(String result, int duration) {
    return switch (result) {
      'completed' =>
        duration > 0
            ? 'Đã kết thúc · ${_formatDuration(duration)}'
            : 'Đã kết thúc',
      'missed' => 'Cuộc gọi nhỡ',
      'rejected' => 'Đã từ chối',
      'canceled' => 'Đã hủy',
      'ongoing' => 'Đang diễn ra',
      'ringing' => 'Đang đổ chuông',
      _ => 'Cuộc gọi',
    };
  }

  static String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  static int _readInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}

class _LocationTimelineCard extends StatelessWidget {
  const _LocationTimelineCard({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final payload = message.payload;
    final address = payload['address']?.toString();
    final label = payload['label']?.toString();
    final latitude = _readDouble(payload['latitude']);
    final longitude = _readDouble(payload['longitude']);

    return Align(
      alignment: message.isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onTap: latitude == null || longitude == null
            ? null
            : () {
                context.push(
                  AppRoutePaths.locationSnapshotViewer,
                  extra: LocationSnapshotRouteExtra(
                    latitude: latitude,
                    longitude: longitude,
                    address: address,
                    label: label,
                  ),
                );
              },
        child: Container(
          width: 280,
          decoration: BoxDecoration(
            color: message.isMine ? null : colors.surface,
            gradient: message.isMine ? colors.loveGradient : null,
            borderRadius: BorderRadius.circular(20),
            border: message.isMine ? null : Border.all(color: colors.border),
            boxShadow: isDark
                ? const []
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (latitude != null && longitude != null)
                SizedBox(
                  height: 130,
                  child: LocationMap(
                    interactive: false,
                    zoom: 15,
                    markers: [
                      LocationMapMarker(
                        latitude: latitude,
                        longitude: longitude,
                        color: colors.primaryRose,
                        icon: Icons.favorite_rounded,
                      ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(13),
                child: Row(
                  children: [
                    Icon(
                      Icons.location_on_rounded,
                      size: 28,
                      color: message.isMine ? Colors.white : colors.primaryRose,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            address == null || address.isEmpty
                                ? (label == null || label.isEmpty
                                      ? 'Vị trí đã chia sẻ'
                                      : label)
                                : address,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: message.isMine ? Colors.white : colors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Nhấn để xem bản đồ',
                            style: TextStyle(
                              fontSize: 11,
                              color: message.isMine
                                  ? Colors.white.withValues(alpha: 0.8)
                                  : colors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      DateFormat('HH:mm').format(message.sentAt),
                      style: TextStyle(
                        fontSize: 10,
                        color: message.isMine
                            ? Colors.white.withValues(alpha: 0.8)
                            : colors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  double? _readDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }
}

class _AttachmentPreview extends StatefulWidget {
  const _AttachmentPreview({
    required this.url,
    required this.type,
    required this.isMine,
  });

  final String url;
  final ChatMessageType type;
  final bool isMine;

  @override
  State<_AttachmentPreview> createState() => _AttachmentPreviewState();
}

class _AttachmentPreviewState extends State<_AttachmentPreview> {
  bool _isDownloading = false;

  @override
  Widget build(BuildContext context) {
    Widget preview;
    if (_isImageAttachment) {
      preview = GestureDetector(
        onTap: () => _openImageViewer(context),
        child: _buildImagePreview(context),
      );
    } else if (_isVideoAttachment) {
      preview = GestureDetector(
        onTap: () => _openVideoViewer(context),
        child: _buildVideoPreview(context),
      );
    } else {
      preview = _buildFilePreview();
    }

    return Stack(
      children: [
        preview,
        Positioned(
          top: 6,
          right: 6,
          child: IconButton.filled(
            tooltip: 'Tải xuống',
            onPressed: _isDownloading ? null : _download,
            icon: _isDownloading
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download_rounded, size: 20),
            style: IconButton.styleFrom(
              minimumSize: const Size(38, 38),
              backgroundColor: Colors.black.withValues(alpha: 0.48),
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.black.withValues(alpha: 0.38),
              disabledForegroundColor: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  bool get _isImageAttachment =>
      _hasExtension({'.jpg', '.jpeg', '.png', '.gif', '.webp', '.heic'});

  bool get _isVideoAttachment =>
      _hasExtension({'.mp4', '.mov', '.m4v', '.webm'});

  bool _hasExtension(Set<String> extensions) {
    final path =
        Uri.tryParse(widget.url)?.path.toLowerCase() ??
        widget.url.toLowerCase();
    return extensions.any(path.endsWith);
  }

  String get _resolvedUrl => ApiConstants.resolveMediaUrl(widget.url);

  Widget _buildFilePreview() {
    final colors = context.loveColors;
    final name =
        (Uri.tryParse(_resolvedUrl)?.pathSegments.lastOrNull ?? 'Tệp đính kèm')
            .replaceAll('%20', ' ');
    return Container(
      width: 220,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: widget.isMine
            ? Colors.white.withValues(alpha: 0.16)
            : colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: widget.isMine ? null : Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          Icon(
            Icons.insert_drive_file_rounded,
            color: widget.isMine ? Colors.white : colors.primaryRose,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: widget.isMine ? Colors.white : colors.ink,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoPreview(BuildContext context) {
    final colors = context.loveColors;
    return Container(
      width: 220,
      height: 124,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        Icons.play_circle_fill_rounded,
        size: 44,
        color: widget.isMine ? Colors.white : colors.primaryRose,
      ),
    );
  }

  Widget _buildImagePreview(BuildContext context) {
    final colors = context.loveColors;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Image.network(
        _resolvedUrl,
        width: 220,
        cacheWidth: 720,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          width: 220,
          height: 124,
          alignment: Alignment.center,
          color: Colors.black.withValues(alpha: 0.12),
          child: Icon(
            Icons.broken_image_outlined,
            color: widget.isMine ? Colors.white : colors.primaryRose,
          ),
        ),
      ),
    );
  }

  void _openImageViewer(BuildContext context) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black,
      builder: (context) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4,
                child: Image.network(
                  _resolvedUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white,
                    size: 48,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: SafeArea(
                child: IconButton.filled(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.14),
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openVideoViewer(BuildContext context) {
    context.push(AppRoutePaths.chatVideoViewer, extra: {'url': _resolvedUrl});
  }

  Future<void> _download() async {
    setState(() => _isDownloading = true);
    try {
      final fileName = _fileName;
      final dio = context.read<DioClient>().dio;
      final file = File(
        '${Directory.systemTemp.path}/${DateTime.now().microsecondsSinceEpoch}_$fileName',
      );
      await dio.download(_resolvedUrl, file.path);
      if (!mounted) return;

      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          title: fileName,
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } on DioException catch (error) {
      _showError(
        error.response?.statusCode == 404
            ? 'Tệp không còn tồn tại.'
            : 'Không thể tải tệp. Vui lòng thử lại.',
      );
    } catch (_) {
      _showError('Không thể lưu tệp. Vui lòng thử lại.');
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  String get _fileName {
    final rawName = Uri.tryParse(widget.url)?.pathSegments.lastOrNull;
    final decoded = rawName == null || rawName.isEmpty
        ? 'tep_dinh_kem'
        : Uri.decodeComponent(rawName);
    return decoded.replaceAll(RegExp(r'[^a-zA-Z0-9._ -]'), '_');
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }
}
