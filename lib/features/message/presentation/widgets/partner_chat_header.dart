import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lovesync_mobile/core/constants/api_constants.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';

class PartnerChatHeader extends StatelessWidget {
  const PartnerChatHeader({
    super.key,
    required this.isConnected,
    this.isPartnerOnline,
    required this.partnerName,
    required this.partnerAvatar,
    required this.onAudioCall,
    required this.onVideoCall,
    required this.onLocation,
  });

  final bool isConnected;
  final bool? isPartnerOnline;
  final String partnerName;
  final String partnerAvatar;
  final VoidCallback onAudioCall;
  final VoidCallback onVideoCall;
  final VoidCallback onLocation;

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;
    final resolvedAvatar = ApiConstants.resolveMediaUrl(partnerAvatar);
    final displayName = partnerName.trim().isEmpty
        ? 'Người ấy'
        : partnerName.trim();
    final isOnline = isPartnerOnline == true;
    final statusText = isPartnerOnline == null
        ? (isConnected ? 'Đã kết nối' : 'Đang kết nối lại...')
        : isOnline
        ? 'Đang hoạt động'
        : 'Không hoạt động';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(8, 10, 12, 12),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          bottom: BorderSide(color: colors.border),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => context.pop(),
            icon: Icon(Icons.arrow_back_rounded, color: colors.ink),
            tooltip: 'Quay lại',
          ),
          const SizedBox(width: 2),
          Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: colors.primaryRoseSoft,
                backgroundImage: resolvedAvatar.isEmpty
                    ? null
                    : NetworkImage(resolvedAvatar),
                child: resolvedAvatar.isEmpty
                    ? Text(
                        displayName.characters.first.toUpperCase(),
                        style: TextStyle(
                          color: colors.primaryRose,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      )
                    : null,
              ),
              Positioned(
                right: -1,
                bottom: 0,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: isOnline
                        ? colors.successSage
                        : colors.inkMuted.withValues(alpha: 0.45),
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.surface, width: 2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  statusText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    color: isOnline ? colors.successSage : colors.inkMuted,
                    fontWeight: isOnline ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          _HeaderActionButton(
            icon: Icons.call_rounded,
            tooltip: 'Gọi thoại',
            onTap: onAudioCall,
          ),
          const SizedBox(width: 6),
          _HeaderActionButton(
            icon: Icons.videocam_rounded,
            tooltip: 'Gọi video',
            onTap: onVideoCall,
          ),
          const SizedBox(width: 6),
          _HeaderActionButton(
            icon: Icons.location_on_rounded,
            tooltip: 'Vị trí trực tiếp',
            onTap: onLocation,
          ),
        ],
      ),
    );
  }
}

class _HeaderActionButton extends StatelessWidget {
  const _HeaderActionButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: colors.primaryRoseSoft,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, size: 19, color: colors.primaryRose),
          ),
        ),
      ),
    );
  }
}
