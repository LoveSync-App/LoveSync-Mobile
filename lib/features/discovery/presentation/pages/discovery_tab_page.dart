import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lovesync_mobile/core/network/dio_client.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';
import 'package:lovesync_mobile/features/discovery/data/datasources/discovery_remote_datasource.dart';
import 'package:lovesync_mobile/features/discovery/domain/entities/discovery_models.dart';
import 'package:lovesync_mobile/features/discovery/presentation/pages/discovery_matches_page.dart';
import 'package:lovesync_mobile/features/discovery/presentation/pages/discovery_onboarding_page.dart';
import 'package:lovesync_mobile/features/discovery/presentation/pages/match_chat_page.dart';
import 'package:lovesync_mobile/features/discovery/presentation/widgets/discovery_sheets.dart';
import 'package:lovesync_mobile/features/discovery/presentation/widgets/discovery_swipe_card.dart';
import 'package:provider/provider.dart';

class DiscoveryTabPage extends StatefulWidget {
  const DiscoveryTabPage({super.key});

  @override
  State<DiscoveryTabPage> createState() => _DiscoveryTabPageState();
}

class _DiscoveryTabPageState extends State<DiscoveryTabPage> {
  late final DiscoveryRemoteDatasource _datasource;

  bool _isLoading = true;
  bool _isSwiping = false;
  DiscoveryProfile? _myProfile;
  List<FeedCandidate> _candidates = const [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _datasource = DiscoveryRemoteDatasource(context.read<DioClient>().dio);
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final profile = await _datasource.getMyProfile();
      if (!mounted) return;
      if (profile == null) {
        setState(() {
          _myProfile = null;
          _candidates = const [];
          _isLoading = false;
        });
        return;
      }
      final feed = await _datasource.getFeed();
      if (!mounted) return;
      setState(() {
        _myProfile = profile;
        _candidates = feed;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Không thể tải danh sách khám phá lúc này.';
      });
    }
  }

  Future<void> _openOnboarding({DiscoveryProfile? existing}) async {
    final updated = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute(
        builder: (_) => DiscoveryOnboardingPage(existingProfile: existing),
      ),
    );
    if (updated == true && mounted) {
      await _loadInitialData();
    }
  }

  Future<void> _openFilters() async {
    final profile = _myProfile;
    if (profile == null) return;

    final result = await showModalBottomSheet<DiscoveryFilterResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DiscoveryFilterSheet(
        initialInterestedIn: profile.interestedIn,
        initialPreferences: profile.preferences,
      ),
    );
    if (result == null || !mounted) return;

    try {
      await _datasource.updatePreferences(
        interestedIn: result.interestedIn,
        minAge: result.minAge,
        maxAge: result.maxAge,
        maxDistanceKm: result.maxDistanceKm,
      );
      if (!mounted) return;
      await _loadInitialData();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cập nhật bộ lọc thất bại, vui lòng thử lại.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _handleSwipe(String action) async {
    if (_candidates.isEmpty || _isSwiping) return;
    final target = _candidates.first;
    HapticFeedback.mediumImpact();

    setState(() {
      _isSwiping = true;
      _candidates = _candidates.sublist(1);
    });

    try {
      final result = await _datasource.swipe(
        targetUserId: target.userId,
        action: action,
      );
      if (!mounted) return;
      if (result.matched && result.match != null) {
        final match = result.match!;
        final openChat = await showDialog<bool>(
          context: context,
          builder: (_) => MatchCelebrationDialog(
            match: match,
            myAvatar: _myProfile?.avatar ?? '',
          ),
        );
        if (openChat == true && mounted) {
          await Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute(
              builder: (_) => MatchChatPage(
                matchId: match.id,
                partnerId: match.partnerId,
                partnerName: match.partnerName,
                partnerAvatar: match.partnerAvatar,
                compatibilityScore: match.compatibilityScore,
                initialIcebreakers: match.aiIcebreakers,
              ),
            ),
          );
        }
      }
      if (_candidates.isEmpty && mounted) {
        final more = await _datasource.getFeed();
        if (mounted && more.isNotEmpty) {
          setState(() => _candidates = more);
        }
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không thể gửi thao tác, vui lòng thử lại.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSwiping = false);
    }
  }

  void _openCandidateDetail(FeedCandidate candidate) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DiscoveryProfileDetailSheet(
        candidate: candidate,
        onPass: () => _handleSwipe('PASS'),
        onLike: () => _handleSwipe('LIKE'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(color: colors.primaryRose),
      );
    }

    if (_errorMessage != null) {
      return _buildErrorState(colors, textTheme);
    }

    if (_myProfile == null) {
      return _buildWelcomeOnboarding(colors, textTheme, isDark);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        children: [
          _buildTopToolbar(colors, textTheme),
          const SizedBox(height: 12),
          Expanded(
            child: _candidates.isEmpty
                ? _buildEmptyFeed(colors, textTheme, isDark)
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_candidates.length > 1)
                        Positioned.fill(
                          child: Transform.scale(
                            scale: 0.95,
                            child: Opacity(
                              opacity: 0.65,
                              child: IgnorePointer(
                                child: DiscoverySwipeCard(
                                  candidate: _candidates[1],
                                  onSwipeLeft: () {},
                                  onSwipeRight: () {},
                                  onTapDetail: () {},
                                ),
                              ),
                            ),
                          ),
                        ),
                      DiscoverySwipeCard(
                        candidate: _candidates.first,
                        onSwipeLeft: () => _handleSwipe('PASS'),
                        onSwipeRight: () => _handleSwipe('LIKE'),
                        onTapDetail: () =>
                            _openCandidateDetail(_candidates.first),
                      ),
                    ],
                  ),
          ),
          if (_candidates.isNotEmpty) ...[
            const SizedBox(height: 14),
            _buildActionControls(colors, isDark),
          ],
        ],
      ),
    );
  }

  Widget _buildTopToolbar(LoveSyncColors colors, TextTheme textTheme) {
    final personaTitle = _myProfile?.aiPersona?.vibeTitle;
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  size: 16,
                  color: colors.primaryRose,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    personaTitle?.isNotEmpty == true
                        ? personaTitle!
                        : 'Khám phá hợp gu cùng AI',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelMedium?.copyWith(
                      color: colors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        _toolbarIconButton(
          icon: Icons.chat_bubble_outline_rounded,
          tooltip: 'Hợp gu & Chat',
          colors: colors,
          onTap: () {
            Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute(
                builder: (_) => DiscoveryMatchesPage(
                  myAvatar: _myProfile?.avatar ?? '',
                ),
              ),
            );
          },
        ),
        const SizedBox(width: 8),
        _toolbarIconButton(
          icon: Icons.tune_rounded,
          tooltip: 'Bộ lọc',
          colors: colors,
          onTap: _openFilters,
        ),
        const SizedBox(width: 8),
        _toolbarIconButton(
          icon: Icons.edit_note_rounded,
          tooltip: 'Chỉnh hồ sơ',
          colors: colors,
          onTap: () => _openOnboarding(existing: _myProfile),
        ),
      ],
    );
  }

  Widget _toolbarIconButton({
    required IconData icon,
    required String tooltip,
    required LoveSyncColors colors,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: colors.surface,
        shape: CircleBorder(side: BorderSide(color: colors.border)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(icon, size: 20, color: colors.ink),
          ),
        ),
      ),
    );
  }

  Widget _buildActionControls(LoveSyncColors colors, bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _circleActionButton(
          icon: Icons.close_rounded,
          iconColor: colors.dangerCrimson,
          size: 58,
          colors: colors,
          isDark: isDark,
          onTap: () => _handleSwipe('PASS'),
        ),
        const SizedBox(width: 18),
        _circleActionButton(
          icon: Icons.info_outline_rounded,
          iconColor: colors.ink,
          size: 46,
          colors: colors,
          isDark: isDark,
          onTap: () => _openCandidateDetail(_candidates.first),
        ),
        const SizedBox(width: 18),
        GestureDetector(
          onTap: () => _handleSwipe('LIKE'),
          child: Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              gradient: colors.loveGradient,
              shape: BoxShape.circle,
              boxShadow: isDark
                  ? const []
                  : [
                      BoxShadow(
                        color: colors.primaryRose.withValues(alpha: 0.32),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
            ),
            child: const Icon(
              Icons.favorite_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
        ),
      ],
    );
  }

  Widget _circleActionButton({
    required IconData icon,
    required Color iconColor,
    required double size,
    required LoveSyncColors colors,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return Material(
      color: colors.surface,
      shape: CircleBorder(side: BorderSide(color: colors.border)),
      elevation: isDark ? 0 : 2,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, color: iconColor, size: size * 0.45),
        ),
      ),
    );
  }

  Widget _buildWelcomeOnboarding(
    LoveSyncColors colors,
    TextTheme textTheme,
    bool isDark,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [colors.surfaceWarm, colors.surface],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: colors.border),
          boxShadow: isDark
              ? const []
              : [
                  BoxShadow(
                    color: colors.ink.withValues(alpha: 0.06),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
        ),
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                gradient: colors.loveGradient,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white,
                size: 36,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Tìm người hợp gu cùng AI',
              textAlign: TextAlign.center,
              style: textTheme.headlineSmall?.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Trả lời nhanh 6 câu hỏi ngắn về sở thích và gu hẹn hò. AI sẽ phân tích độ hợp gu và gợi ý những người cùng tần số nhất cho bạn.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: colors.inkMuted,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 22),
            _featureBullet(
              Icons.psychology_alt_rounded,
              'Chấm % hợp gu & lý do kết nối thông minh từ AI',
              colors,
              textTheme,
            ),
            const SizedBox(height: 10),
            _featureBullet(
              Icons.location_on_outlined,
              'Lọc linh hoạt theo độ tuổi, giới tính & khoảng cách',
              colors,
              textTheme,
            ),
            const SizedBox(height: 10),
            _featureBullet(
              Icons.favorite_border_rounded,
              'Lên chính thức Couple Space bất cứ khi nào cả hai sẵn sàng',
              colors,
              textTheme,
            ),
            const SizedBox(height: 26),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: colors.loveGradient,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () => _openOnboarding(),
                  child: const Text(
                    'Bắt đầu tạo hồ sơ (2 phút)',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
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

  Widget _featureBullet(
    IconData icon,
    String text,
    LoveSyncColors colors,
    TextTheme textTheme,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: colors.primaryRoseSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 18, color: colors.primaryRoseDeep),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: textTheme.bodyMedium?.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyFeed(
    LoveSyncColors colors,
    TextTheme textTheme,
    bool isDark,
  ) {
    return Center(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: colors.border),
          boxShadow: isDark
              ? const []
              : [
                  BoxShadow(
                    color: colors.ink.withValues(alpha: 0.05),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.explore_off_rounded,
              size: 48,
              color: colors.primaryRose,
            ),
            const SizedBox(height: 14),
            Text(
              'Bạn đã xem hết gợi ý quanh đây',
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Thử mở rộng độ tuổi, khoảng cách hoặc quay lại sau để AI gợi ý thêm những người mới nhé.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: colors.inkMuted),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: colors.border),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: _openFilters,
                  icon: Icon(Icons.tune_rounded, color: colors.primaryRose),
                  label: Text(
                    'Mở bộ lọc',
                    style: TextStyle(color: colors.ink),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors.primaryRose,
                    shape: const StadiumBorder(),
                  ),
                  onPressed: _loadInitialData,
                  icon: const Icon(Icons.refresh_rounded, color: Colors.white),
                  label: const Text(
                    'Tải lại',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(LoveSyncColors colors, TextTheme textTheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.wifi_off_rounded,
              size: 44,
              color: colors.inkMuted,
            ),
            const SizedBox(height: 12),
            Text(
              _errorMessage ?? 'Đã có lỗi xảy ra',
              textAlign: TextAlign.center,
              style: textTheme.bodyLarge?.copyWith(color: colors.ink),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.primaryRose,
                shape: const StadiumBorder(),
              ),
              onPressed: _loadInitialData,
              child: const Text(
                'Thử lại',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
