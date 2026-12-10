import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lovesync_mobile/app_routes.dart';
import 'package:lovesync_mobile/core/network/dio_client.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';
import 'package:lovesync_mobile/features/couple/data/datasources/couple_remote_datasource.dart';
import 'package:lovesync_mobile/features/couple/data/repositories/couple_repository_impl.dart';
import 'package:lovesync_mobile/features/couple/domain/usecases/post_create_couple.dart';
import 'package:provider/provider.dart';

class PartnerInfoPage extends StatefulWidget {
  final String userFullName;
  final String userAvatarUrl;
  final String partnerName;
  final String partnerAvatarUrl;
  final String partnerCode;

  const PartnerInfoPage({
    super.key,
    required this.userFullName,
    required this.userAvatarUrl,
    required this.partnerName,
    required this.partnerAvatarUrl,
    required this.partnerCode,
  });

  @override
  State<PartnerInfoPage> createState() => _PartnerInfoPageState();
}

class _PartnerInfoPageState extends State<PartnerInfoPage> {
  late final PostCreateCouple _postCreateCouple;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _postCreateCouple = PostCreateCouple(
      CoupleRepositoryImpl(
        CoupleRemoteDatasource(context.read<DioClient>().dio),
      ),
    );
  }

  Future<void> _handleConfirmConnection() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    try {
      await _postCreateCouple(widget.partnerCode);
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Đã gửi lời mời kết nối thành công!'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        router.go(AppRoutePaths.coupleCode);
      }
    } on DioException {
      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Không thể gửi lời mời. Vui lòng thử lại.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 28,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Hero Couple Match Card (Soft surface with rose focal accents)
                      Container(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [colors.surfaceWarm, colors.surface],
                          ),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: colors.border),
                          boxShadow: isDark
                              ? const []
                              : [
                                  BoxShadow(
                                    color: colors.primaryRose.withValues(
                                      alpha: 0.08,
                                    ),
                                    blurRadius: 22,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                        ),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: colors.primaryRoseSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.auto_awesome_rounded,
                                    size: 14,
                                    color: colors.primaryRoseDeep,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Sẵn sàng đồng bộ',
                                    style: TextStyle(
                                      color: colors.primaryRoseDeep,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 22),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _buildAvatarColumn(
                                    colors: colors,
                                    name: widget.userFullName,
                                    avatarUrl: widget.userAvatarUrl,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(top: 20),
                                  child: Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      gradient: colors.loveGradient,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: colors.primaryRose.withValues(
                                            alpha: 0.28,
                                          ),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.favorite_rounded,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: _buildAvatarColumn(
                                    colors: colors,
                                    name: widget.partnerName,
                                    avatarUrl: widget.partnerAvatarUrl,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 22),
                            Text(
                              'Đã tìm thấy người ấy!',
                              textAlign: TextAlign.center,
                              style: textTheme.headlineMedium?.copyWith(
                                color: colors.ink,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text.rich(
                              TextSpan(
                                style: textTheme.bodyMedium?.copyWith(
                                  color: colors.inkMuted,
                                  height: 1.45,
                                ),
                                children: [
                                  const TextSpan(
                                    text: 'Gửi lời mời kết nối với ',
                                  ),
                                  TextSpan(
                                    text: widget.partnerName,
                                    style: TextStyle(
                                      color: colors.primaryRoseDeep,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const TextSpan(
                                    text:
                                        ' để mở không gian riêng tư cho hai bạn.',
                                  ),
                                ],
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Bento Feature Highlights
                      Row(
                        children: [
                          Expanded(
                            child: _buildFeatureCard(
                              colors: colors,
                              textTheme: textTheme,
                              icon: Icons.photo_library_outlined,
                              title: 'Kỷ niệm chung',
                              subtitle: 'Album & nhật ký',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildFeatureCard(
                              colors: colors,
                              textTheme: textTheme,
                              icon: Icons.event_available_outlined,
                              title: 'Đếm ngày yêu',
                              subtitle: 'Nhắc lịch sự kiện',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildFeatureCard(
                              colors: colors,
                              textTheme: textTheme,
                              icon: Icons.lock_outline_rounded,
                              title: 'Chat bảo mật',
                              subtitle: 'Mã hóa đầu cuối',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildFeatureCard(
                              colors: colors,
                              textTheme: textTheme,
                              icon: Icons.location_on_outlined,
                              title: 'Chia sẻ vị trí',
                              subtitle: 'Kết nối mọi lúc',
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      const SizedBox(height: 24),
                      // Primary CTA
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: colors.loveGradient,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: isDark
                              ? const []
                              : [
                                  BoxShadow(
                                    color: colors.primaryRose.withValues(
                                      alpha: 0.24,
                                    ),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                        ),
                        child: FilledButton(
                          onPressed: _isSubmitting
                              ? null
                              : _handleConfirmConnection,
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                          ),
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Xác nhận kết nối'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: _isSubmitting
                            ? null
                            : () {
                                if (mounted) Navigator.pop(context);
                              },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colors.inkMuted,
                          side: BorderSide(color: colors.border),
                          shape: const StadiumBorder(),
                          minimumSize: const Size(double.infinity, 50),
                        ),
                        child: const Text('Không phải người ấy? Thử lại'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildAvatarColumn({
    required LoveSyncColors colors,
    required String name,
    required String avatarUrl,
  }) {
    final trimmedName = name.trim();
    final initial = trimmedName.isNotEmpty
        ? trimmedName.characters.first.toUpperCase()
        : '?';
    final hasUrl = avatarUrl.trim().isNotEmpty;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 82,
          height: 82,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: colors.surface,
            shape: BoxShape.circle,
            border: Border.all(
              color: colors.primaryRose.withValues(alpha: 0.35),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: colors.primaryRose.withValues(alpha: 0.12),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipOval(
            child: hasUrl
                ? Image.network(
                    avatarUrl,
                    fit: BoxFit.cover,
                    cacheWidth: 240,
                    errorBuilder: (_, _, _) => _avatarFallback(colors, initial),
                  )
                : _avatarFallback(colors, initial),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: colors.primaryRoseSoft,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            trimmedName.isEmpty ? 'Bạn' : trimmedName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.ink,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _avatarFallback(LoveSyncColors colors, String initial) {
    return Container(
      color: colors.primaryRoseSoft,
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: colors.primaryRoseDeep,
        ),
      ),
    );
  }

  Widget _buildFeatureCard({
    required LoveSyncColors colors,
    required TextTheme textTheme,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: colors.primaryRoseSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: colors.primaryRoseDeep),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelLarge?.copyWith(fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.inkMuted,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
