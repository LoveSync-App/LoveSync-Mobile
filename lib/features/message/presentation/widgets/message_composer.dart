import 'dart:io';

import 'package:flutter/material.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';

class MessageComposer extends StatelessWidget {
  const MessageComposer({
    super.key,
    required this.controller,
    required this.onSend,
    required this.onPickFile,
    required this.onPickImage,
    required this.onLocation,
    required this.selectedAttachments,
    required this.onRemoveAttachment,
    this.isSending = false,
  });

  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback onPickFile;
  final VoidCallback onPickImage;
  final VoidCallback onLocation;
  final List<File> selectedAttachments;
  final ValueChanged<File> onRemoveAttachment;
  final bool isSending;

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 10, 12, 12),
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border(
            top: BorderSide(color: colors.border),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selectedAttachments.isNotEmpty) ...[
              SizedBox(
                height: 74,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(top: 6, right: 6),
                  itemCount: selectedAttachments.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final attachment = selectedAttachments[index];
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        _AttachmentPreview(file: attachment),
                        Positioned(
                          top: -6,
                          right: -6,
                          child: GestureDetector(
                            onTap: isSending
                                ? null
                                : () => onRemoveAttachment(attachment),
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: colors.primaryRose,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: colors.surface,
                                  width: 1.5,
                                ),
                              ),
                              child: const Icon(
                                Icons.close_rounded,
                                size: 13,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _ComposerIconButton(
                  icon: Icons.add_photo_alternate_rounded,
                  tooltip: 'Gửi ảnh',
                  badgeCount: selectedAttachments.length,
                  onTap: isSending ? null : onPickImage,
                ),
                _ComposerIconButton(
                  icon: Icons.attach_file_rounded,
                  tooltip: 'Đính kèm tệp',
                  onTap: isSending ? null : onPickFile,
                ),
                _ComposerIconButton(
                  icon: Icons.location_on_rounded,
                  tooltip: 'Chia sẻ vị trí',
                  onTap: isSending ? null : onLocation,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: TextField(
                    controller: controller,
                    enabled: !isSending,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.newline,
                    style: TextStyle(color: colors.ink, fontSize: 14.5),
                    decoration: InputDecoration(
                      hintText: 'Nhắn gì đó...',
                      hintStyle: TextStyle(
                        color: colors.inkMuted.withValues(alpha: 0.75),
                        fontSize: 14,
                      ),
                      filled: true,
                      fillColor: colors.surfaceWarm,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 11,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(
                          color: colors.border.withValues(alpha: 0.8),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(
                          color: colors.border.withValues(alpha: 0.8),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(
                          color: colors.primaryRose,
                          width: 1.3,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: isSending ? null : colors.loveGradient,
                    color: isSending ? colors.surfaceWarm : null,
                    shape: BoxShape.circle,
                    boxShadow: isDark || isSending
                        ? const []
                        : [
                            BoxShadow(
                              color: colors.primaryRose.withValues(alpha: 0.28),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: isSending ? null : onSend,
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Center(
                          child: isSending
                              ? SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: colors.primaryRose,
                                  ),
                                )
                              : const Icon(
                                  Icons.send_rounded,
                                  size: 20,
                                  color: Colors.white,
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ComposerIconButton extends StatelessWidget {
  const _ComposerIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final iconWidget = Icon(
      icon,
      size: 22,
      color: onTap == null
          ? colors.inkMuted.withValues(alpha: 0.45)
          : colors.primaryRose,
    );

    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 38,
            height: 42,
            child: Center(
              child: badgeCount > 0
                  ? Badge(
                      backgroundColor: colors.primaryRose,
                      label: Text(badgeCount.toString()),
                      child: iconWidget,
                    )
                  : iconWidget,
            ),
          ),
        ),
      ),
    );
  }
}

class _AttachmentPreview extends StatelessWidget {
  const _AttachmentPreview({required this.file});

  final File file;

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final fileName = file.path.split(Platform.pathSeparator).last;
    final isImage = _isImageFile(fileName);

    if (isImage) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.file(file, width: 64, height: 64, fit: BoxFit.cover),
      );
    }

    return Container(
      width: 132,
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surfaceWarm,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          Icon(
            Icons.insert_drive_file_rounded,
            color: colors.primaryRose,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              fileName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colors.ink,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _isImageFile(String fileName) {
    final lowerName = fileName.toLowerCase();
    return lowerName.endsWith('.jpg') ||
        lowerName.endsWith('.jpeg') ||
        lowerName.endsWith('.png') ||
        lowerName.endsWith('.gif') ||
        lowerName.endsWith('.webp');
  }
}
