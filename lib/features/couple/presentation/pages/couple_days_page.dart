import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lovesync_mobile/app_routes.dart';
import 'package:lovesync_mobile/core/network/dio_client.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';
import 'package:lovesync_mobile/features/couple/data/datasources/couple_remote_datasource.dart';
import 'package:lovesync_mobile/features/couple/data/repositories/couple_repository_impl.dart';
import 'package:lovesync_mobile/features/couple/domain/usecases/get_my_couple.dart';
import 'package:lovesync_mobile/features/couple/domain/usecases/get_my_couple_days.dart';
import 'package:lovesync_mobile/features/couple/domain/usecases/update_couple_start_date.dart';
import 'package:lovesync_mobile/shared/widgets/couple_shell_scaffold.dart';
import 'package:provider/provider.dart';
import 'package:skeletonizer/skeletonizer.dart';

class CoupleDaysPage extends StatefulWidget {
  const CoupleDaysPage({super.key});

  @override
  State<CoupleDaysPage> createState() => _CoupleDaysPageState();
}

class _CoupleDaysPageState extends State<CoupleDaysPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;
  late final Animation<double> _heartAnimation;

  // final double progress = (50 % 365) / 365;

  late final GetMyCouple _getMyCouple;
  late final GetMyCoupleDays _getMyCoupleDays;
  late final UpdateCoupleStartDate _updateCoupleStartDate;

  bool isLoading = true;
  bool _hasCoupleData = false;
  double progress = 0.0;
  int days = 0;
  DateTime? startDate;
  bool isSavingStartDate = false;
  String userName = '';
  String userAvatar = '';
  String partnerName = '';
  String partnerAvatar = '';

  Future<void> _fetchCouple({bool showLoading = true}) async {
    try {
      if (showLoading && mounted) {
        setState(() {
          isLoading = true;
        });
      }

      final couple = await _getMyCouple.call();

      if (!mounted) return;

      setState(() {
        _hasCoupleData = true;
        userName = couple.userName;
        userAvatar = couple.userAvatar;
        partnerName = couple.partnerName;
        partnerAvatar = couple.partnerAvatar;
      });

      await _fetchCoupleDays();
    } on DioException catch (e) {
      if (!mounted) return;
      if (e.response?.statusCode == 404) {
        setState(() => _hasCoupleData = false);
        context.go(AppRoutePaths.coupleCode);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không thể tải thông tin cặp đôi. Vui lòng thử lại.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã xảy ra lỗi khi tải dữ liệu cặp đôi.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted && showLoading) setState(() => isLoading = false);
    }
  }

  Future<void> _refreshCouple() {
    return _fetchCouple(showLoading: false);
  }

  Future<void> _fetchCoupleDays() async {
    final coupleDay = await _getMyCoupleDays.call();
    if (!mounted) return;

    setState(() {
      days = coupleDay.loveDays;
      startDate = coupleDay.startDate?.toLocal();
      progress = (days % 365) / 365;
    });
  }

  Future<void> _pickStartDate() async {
    if (isSavingStartDate) return;
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      locale: const Locale('vi', 'VN'),
      initialDate: startDate ?? now,
      firstDate: DateTime(1900),
      lastDate: DateTime(now.year, now.month, now.day),
      helpText: 'Chọn ngày bắt đầu yêu nhau',
      cancelText: 'Hủy',
      confirmText: 'Lưu',
    );
    if (selected == null || !mounted) return;

    setState(() => isSavingStartDate = true);
    try {
      final result = await _updateCoupleStartDate(selected);
      if (!mounted) return;
      setState(() {
        days = result.loveDays;
        startDate = result.startDate?.toLocal() ?? selected;
        progress = (days % 365) / 365;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã cập nhật ngày bắt đầu yêu nhau.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on DioException catch (error) {
      if (!mounted) return;
      final data = error.response?.data;
      final message = data is Map
          ? data['message']?.toString()
          : 'Không thể cập nhật ngày bắt đầu.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message ?? 'Không thể cập nhật ngày bắt đầu.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => isSavingStartDate = false);
    }
  }

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat(reverse: true);

    _heartAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.2), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.2, end: 1.0), weight: 20),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.15), weight: 20),
      TweenSequenceItem(tween: Tween(begin: 1.15, end: 1.0), weight: 20),
    ]).animate(_animationController);

    final repository = CoupleRepositoryImpl(
      CoupleRemoteDatasource(context.read<DioClient>().dio),
    );
    _getMyCouple = GetMyCouple(repository);
    _getMyCoupleDays = GetMyCoupleDays(repository);
    _updateCoupleStartDate = UpdateCoupleStartDate(repository);

    CoupleShellScaffold.coupleChangedSignal.addListener(_onCoupleChanged);
    _fetchCouple();
  }

  void _onCoupleChanged() {
    if (mounted) {
      _fetchCouple();
    }
  }

  @override
  void dispose() {
    CoupleShellScaffold.coupleChangedSignal.removeListener(_onCoupleChanged);
    _animationController.dispose();
    super.dispose();
  }

  int get _nextMilestoneDays {
    if (days < 100) return 100;
    final nextHundred = ((days ~/ 100) + 1) * 100;
    final nextYear = ((days ~/ 365) + 1) * 365;
    return nextYear < nextHundred ? nextYear : nextHundred;
  }

  Widget _avatarBadge({
    required LoveSyncColors colors,
    required String avatarUrl,
    required String name,
  }) {
    final trimmedName = name.trim();
    final initial = trimmedName.isNotEmpty
        ? trimmedName.characters.first.toUpperCase()
        : '?';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 78,
          height: 78,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: colors.surface,
            shape: BoxShape.circle,
            border: Border.all(
              color: colors.primaryRose.withValues(alpha: 0.42),
              width: 2,
            ),
          ),
          child: ClipOval(
            child: avatarUrl.isNotEmpty
                ? Image.network(
                    avatarUrl,
                    fit: BoxFit.cover,
                    cacheWidth: 220,
                    errorBuilder: (_, _, _) => Container(
                      color: colors.primaryRoseSoft,
                      alignment: Alignment.center,
                      child: Text(
                        initial,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: colors.primaryRoseDeep,
                        ),
                      ),
                    ),
                  )
                : Container(
                    color: colors.primaryRoseSoft,
                    alignment: Alignment.center,
                    child: Text(
                      initial,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: colors.primaryRoseDeep,
                      ),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: colors.primaryRoseSoft,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            trimmedName.isEmpty ? '...' : trimmedName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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

  Widget _bentoActionCard({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleMedium?.copyWith(fontSize: 15),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (isLoading || !_hasCoupleData) {
      return Center(
        child: isLoading
            ? CircularProgressIndicator(color: colors.primaryRose)
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Không thể tải thông tin cặp đôi',
                    style: textTheme.bodyMedium?.copyWith(color: colors.inkMuted),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _fetchCouple,
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
      );
    }

    final yearIndex = (days ~/ 365) + 1;
    final yearLabel = yearIndex == 1 ? 'năm đầu tiên' : 'năm thứ $yearIndex';
    final nextMilestone = _nextMilestoneDays;
    final remainingToMilestone = (nextMilestone - days).clamp(0, 99999);

    return RefreshIndicator(
      onRefresh: _refreshCouple,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Skeletonizer(
              enabled: isLoading,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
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
                            color: colors.primaryRose.withValues(alpha: 0.08),
                            blurRadius: 22,
                            offset: const Offset(0, 10),
                          ),
                        ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Expanded(
                          child: _avatarBadge(
                            colors: colors,
                            avatarUrl: userAvatar,
                            name: userName,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: AnimatedBuilder(
                            animation: _heartAnimation,
                            builder: (context, child) {
                              return Transform.scale(
                                scale: _heartAnimation.value,
                                child: Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    gradient: colors.loveGradient,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.favorite_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        Expanded(
                          child: _avatarBadge(
                            colors: colors,
                            avatarUrl: partnerAvatar,
                            name: partnerName,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Text(
                      '$days',
                      style: textTheme.displayLarge?.copyWith(
                        fontSize: 56,
                        height: 1.0,
                        color: colors.primaryRose,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'ngày bên nhau',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 18),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress.clamp(0.0, 1.0),
                        minHeight: 7,
                        backgroundColor: colors.primaryRoseSoft,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          colors.primaryRose,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${(progress * 100).toStringAsFixed(0)}% $yearLabel',
                          style: textTheme.labelSmall?.copyWith(
                            color: colors.inkMuted,
                          ),
                        ),
                        Material(
                          color: colors.primaryRoseSoft,
                          borderRadius: BorderRadius.circular(999),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: isSavingStartDate ? null : _pickStartDate,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (isSavingStartDate)
                                    SizedBox.square(
                                      dimension: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: colors.primaryRoseDeep,
                                      ),
                                    )
                                  else
                                    Icon(
                                      Icons.edit_calendar_outlined,
                                      size: 14,
                                      color: colors.primaryRoseDeep,
                                    ),
                                  const SizedBox(width: 6),
                                  Text(
                                    startDate == null
                                        ? 'Đặt ngày bắt đầu'
                                        : DateFormat(
                                            'dd/MM/yyyy',
                                          ).format(startDate!),
                                    style: TextStyle(
                                      color: colors.primaryRoseDeep,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _bentoActionCard(
                    icon: Icons.chat_bubble_rounded,
                    iconBg: colors.primaryRoseSoft,
                    iconColor: colors.primaryRose,
                    title: 'Nhắn tin',
                    subtitle: 'Riêng tư E2EE',
                    onTap: () => context.push(AppRoutePaths.chat),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _bentoActionCard(
                    icon: Icons.location_on_rounded,
                    iconBg: colors.secondaryPeachSoft,
                    iconColor: colors.secondaryPeach,
                    title: 'Vị trí trực tiếp',
                    subtitle: 'Xem bản đồ chung',
                    onTap: () => context.push(AppRoutePaths.locationLiveMap),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colors.primaryRoseSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      color: colors.primaryRose,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cột mốc $nextMilestone ngày yêu',
                          style: textTheme.titleMedium?.copyWith(fontSize: 15),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          remainingToMilestone == 0
                              ? 'Hôm nay là ngày kỷ niệm đặc biệt của hai bạn!'
                              : 'Còn $remainingToMilestone ngày nữa — hãy lưu lại kỉ niệm nhé',
                          style: textTheme.bodyMedium?.copyWith(fontSize: 13),
                        ),
                      ],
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
