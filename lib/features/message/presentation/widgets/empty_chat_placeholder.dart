import 'package:flutter/material.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';

class EmptyChatPlaceholder extends StatelessWidget {
  const EmptyChatPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: colors.primaryRoseSoft,
                shape: BoxShape.circle,
                border: Border.all(
                  color: colors.primaryRose.withValues(alpha: 0.25),
                ),
              ),
              child: Icon(
                Icons.favorite_rounded,
                size: 32,
                color: colors.primaryRose,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Không gian riêng của hai bạn',
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: colors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Mọi tin nhắn đều được mã hóa đầu cuối. Hãy gửi lời chào đầu tiên cho người ấy nhé!',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                fontSize: 13.5,
                height: 1.45,
                color: colors.inkMuted,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    size: 14,
                    color: colors.successSage,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Bảo mật E2EE',
                    style: textTheme.labelSmall?.copyWith(
                      color: colors.inkMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
