import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lovesync_mobile/app_routes.dart';
import 'package:lovesync_mobile/core/constants/api_constants.dart';
import 'package:lovesync_mobile/core/network/dio_client.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';
import 'package:lovesync_mobile/features/memory/data/datasources/memory_remote_datasource.dart';
import 'package:lovesync_mobile/features/memory/data/repositories/memory_repository_impl.dart';
import 'package:lovesync_mobile/features/memory/domain/entities/memory_response.dart';
import 'package:lovesync_mobile/features/memory/domain/usecases/delete_memory.dart';
import 'package:lovesync_mobile/features/memory/domain/usecases/get_all_memories.dart';
import 'package:provider/provider.dart';
import 'package:skeletonizer/skeletonizer.dart';

enum _MemoryViewMode { grid, feed }

class _MonthGroup {
  final int year;
  final int month;
  final List<MemoryResponse> items;

  const _MonthGroup({
    required this.year,
    required this.month,
    required this.items,
  });
}

class MemoryListPage extends StatefulWidget {
  const MemoryListPage({super.key});

  @override
  State<StatefulWidget> createState() => _MemoryListPageState();
}

class _MemoryListPageState extends State<MemoryListPage> {
  late final GetAllMemories _getAllMemories;
  late final DeleteMemory _deleteMemoryUsecase;

  bool _isLoading = false;
  bool _isFetching = false;
  bool _isDeleting = false;
  bool _hasLoadedOnce = false;
  bool _wasVisible = false;
  _MemoryViewMode _viewMode = _MemoryViewMode.grid;

  List<MemoryResponse> memories = [];

  @override
  void initState() {
    super.initState();
    final repository = MemoryRepositoryImpl(
      MemoryRemoteDatasource(context.read<DioClient>().dio),
    );

    _getAllMemories = GetAllMemories(repository);
    _deleteMemoryUsecase = DeleteMemory(repository);

    _fetchMemories();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isVisible = TickerMode.of(context);
    if (isVisible && !_wasVisible && _hasLoadedOnce) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _fetchMemories(showLoading: false);
      });
    }
    _wasVisible = isVisible;
  }

  Future<void> _fetchMemories({bool showLoading = true}) async {
    if (_isFetching) return;
    _isFetching = true;
    if (showLoading && mounted) {
      setState(() => _isLoading = true);
    }

    try {
      final loadedMemories = await _getAllMemories();
      loadedMemories.sort((a, b) => b.time.compareTo(a.time));
      if (mounted) setState(() => memories = loadedMemories);
    } on DioException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lỗi khi tải kỷ niệm'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      _isFetching = false;
      _hasLoadedOnce = true;
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _refreshMemories() => _fetchMemories(showLoading: false);

  Future<void> _openShareMemory() async {
    final created = await context.push<bool>(AppRoutePaths.memoryCreate);
    if (created == true && mounted) {
      await _fetchMemories(showLoading: false);
    }
  }

  List<_MonthGroup> _groupByMonth(List<MemoryResponse> list) {
    final groups = <_MonthGroup>[];
    for (final item in list) {
      if (groups.isNotEmpty &&
          groups.last.year == item.time.year &&
          groups.last.month == item.time.month) {
        groups.last.items.add(item);
      } else {
        groups.add(
          _MonthGroup(
            year: item.time.year,
            month: item.time.month,
            items: [item],
          ),
        );
      }
    }
    return groups;
  }

  Future<void> _openFullscreenViewer(MemoryResponse tapped) async {
    final index = memories.indexWhere((m) => m.id == tapped.id);
    if (index < 0 || !mounted) return;

    await Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black,
        transitionDuration: const Duration(milliseconds: 240),
        reverseTransitionDuration: const Duration(milliseconds: 200),
        pageBuilder: (context, animation, secondaryAnimation) {
          return FadeTransition(
            opacity: animation,
            child: _MemoryFullscreenViewer(
              memories: List<MemoryResponse>.from(memories),
              initialIndex: index,
              onRequestDelete: (memory) => _confirmAndDelete(memory),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showCardActionsSheet(MemoryResponse memory) async {
    HapticFeedback.mediumImpact();
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.primaryRoseSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.fullscreen_rounded,
                      color: colors.primaryRose,
                    ),
                  ),
                  title: Text(
                    'Xem toàn màn hình',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colors.ink,
                    ),
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _openFullscreenViewer(memory);
                  },
                ),
                const SizedBox(height: 6),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.dangerCrimson.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.delete_outline_rounded,
                      color: colors.dangerCrimson,
                    ),
                  ),
                  title: Text(
                    'Xóa kỷ niệm này',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colors.dangerCrimson,
                    ),
                  ),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    await _confirmAndDelete(memory);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<bool> _confirmAndDelete(MemoryResponse memory) async {
    if (_isDeleting || !mounted) return false;
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        title: Text(
          'Xóa kỷ niệm?',
          style: textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: colors.ink,
          ),
        ),
        content: Text(
          'Khoảnh khắc này sẽ bị xóa vĩnh viễn khỏi album chung của hai bạn.',
          style: textTheme.bodyMedium?.copyWith(
            color: colors.inkMuted,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              'Giữ lại',
              style: TextStyle(
                color: colors.inkMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.dangerCrimson,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return false;

    setState(() => _isDeleting = true);
    try {
      await _deleteMemoryUsecase(memoryId: memory.id);
      if (!mounted) return false;
      setState(() {
        memories.removeWhere((item) => item.id == memory.id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã xóa kỷ niệm'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return true;
    } on DioException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không thể xóa kỷ niệm. Vui lòng thử lại.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return false;
    } finally {
      if (mounted) {
        setState(() => _isDeleting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: [
          if (_isLoading)
            _buildSkeletonView(colors, isDark)
          else
            RefreshIndicator(
              color: colors.primaryRose,
              onRefresh: _refreshMemories,
              child: memories.isEmpty
                  ? _buildEmptyState(colors, isDark)
                  : _buildMemoryContent(colors, isDark),
            ),
          if (!_isLoading && memories.isNotEmpty)
            Positioned(
              right: 20,
              bottom: 16,
              child: _buildCameraFab(colors, isDark),
            ),
        ],
      ),
    );
  }

  Widget _buildSkeletonView(LoveSyncColors colors, bool isDark) {
    return Skeletonizer(
      enabled: true,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 110,
                    height: 24,
                    decoration: BoxDecoration(
                      color: colors.surfaceWarm,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 84,
                    height: 14,
                    decoration: BoxDecoration(
                      color: colors.surfaceWarm,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  children: [
                    _skeletonCard(colors, 210),
                    const SizedBox(height: 12),
                    _skeletonCard(colors, 175),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  children: [
                    _skeletonCard(colors, 175),
                    const SizedBox(height: 12),
                    _skeletonCard(colors, 210),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _skeletonCard(LoveSyncColors colors, double height) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: colors.surfaceWarm,
        borderRadius: BorderRadius.circular(20),
      ),
    );
  }

  Widget _buildEmptyState(LoveSyncColors colors, bool isDark) {
    final textTheme = Theme.of(context).textTheme;
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: colors.primaryRoseSoft,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: colors.primaryRose.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Icon(
                      Icons.photo_library_outlined,
                      size: 38,
                      color: colors.primaryRose,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Chưa có kỷ niệm nào',
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Chụp bức ảnh đầu tiên để bắt đầu cuốn album riêng tư của hai bạn.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.inkMuted,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: colors.loveGradient,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: isDark
                          ? const []
                          : [
                              BoxShadow(
                                color: colors.primaryRose.withValues(
                                  alpha: 0.28,
                                ),
                                blurRadius: 16,
                                offset: const Offset(0, 8),
                              ),
                            ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: _openShareMemory,
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 14,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.camera_alt_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Lưu khoảnh khắc đầu tiên',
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
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMemoryContent(LoveSyncColors colors, bool isDark) {
    final groups = _groupByMonth(memories);

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          sliver: SliverToBoxAdapter(
            child: _buildTopHeader(colors, isDark),
          ),
        ),
        for (final group in groups) ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            sliver: SliverToBoxAdapter(
              child: _buildMonthHeader(group, colors),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: _viewMode == _MemoryViewMode.grid
                    ? KeyedSubtree(
                        key: ValueKey('grid-${group.year}-${group.month}'),
                        child: _buildBentoGridSection(group.items, colors, isDark),
                      )
                    : KeyedSubtree(
                        key: ValueKey('feed-${group.year}-${group.month}'),
                        child: _buildFeedSection(group.items, colors, isDark),
                      ),
              ),
            ),
          ),
        ],
        const SliverPadding(padding: EdgeInsets.only(bottom: 108)),
      ],
    );
  }

  Widget _buildTopHeader(LoveSyncColors colors, bool isDark) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Kỷ niệm',
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: colors.ink,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${memories.length} khoảnh khắc cùng nhau',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.inkMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildViewToggleButton(
                icon: Icons.grid_view_rounded,
                tooltip: 'Xem dạng lưới',
                selected: _viewMode == _MemoryViewMode.grid,
                colors: colors,
                onTap: () {
                  if (_viewMode != _MemoryViewMode.grid) {
                    HapticFeedback.selectionClick();
                    setState(() => _viewMode = _MemoryViewMode.grid);
                  }
                },
              ),
              const SizedBox(width: 2),
              _buildViewToggleButton(
                icon: Icons.view_agenda_rounded,
                tooltip: 'Xem dạng feed lớn',
                selected: _viewMode == _MemoryViewMode.feed,
                colors: colors,
                onTap: () {
                  if (_viewMode != _MemoryViewMode.feed) {
                    HapticFeedback.selectionClick();
                    setState(() => _viewMode = _MemoryViewMode.feed);
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildViewToggleButton({
    required IconData icon,
    required String tooltip,
    required bool selected,
    required LoveSyncColors colors,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: selected ? colors.primaryRoseSoft : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 18,
              color: selected ? colors.primaryRose : colors.inkMuted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMonthHeader(_MonthGroup group, LoveSyncColors colors) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            gradient: colors.loveGradient,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'Tháng ${group.month}, ${group.year}',
          style: textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: colors.ink,
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: colors.surfaceWarm,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: colors.border.withValues(alpha: 0.7)),
          ),
          child: Text(
            '${group.items.length} khoảnh khắc',
            style: textTheme.labelSmall?.copyWith(
              color: colors.inkMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBentoGridSection(
    List<MemoryResponse> items,
    LoveSyncColors colors,
    bool isDark,
  ) {
    if (items.length == 1) {
      return _buildBentoCard(
        memory: items.first,
        aspectRatio: 4 / 3.4,
        colors: colors,
        isDark: isDark,
        isFeaturedSingle: true,
      );
    }

    final leftItems = <Widget>[];
    final rightItems = <Widget>[];

    for (var i = 0; i < items.length; i++) {
      final memory = items[i];
      final aspectRatio = (i % 4 == 0 || i % 4 == 3) ? 0.78 : 0.98;
      final card = _buildBentoCard(
        memory: memory,
        aspectRatio: aspectRatio,
        colors: colors,
        isDark: isDark,
      );

      if (i.isEven) {
        if (leftItems.isNotEmpty) leftItems.add(const SizedBox(height: 12));
        leftItems.add(card);
      } else {
        if (rightItems.isNotEmpty) rightItems.add(const SizedBox(height: 12));
        rightItems.add(card);
      }
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Column(children: leftItems)),
        const SizedBox(width: 12),
        Expanded(child: Column(children: rightItems)),
      ],
    );
  }

  Widget _buildFeedSection(
    List<MemoryResponse> items,
    LoveSyncColors colors,
    bool isDark,
  ) {
    return Column(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 16),
          _buildFeedCard(items[i], colors, isDark),
        ],
      ],
    );
  }

  Widget _buildBentoCard({
    required MemoryResponse memory,
    required double aspectRatio,
    required LoveSyncColors colors,
    required bool isDark,
    bool isFeaturedSingle = false,
  }) {
    final resolvedUrl = ApiConstants.resolveMediaUrl(memory.fileUrl);
    final caption = memory.description.trim();
    final dateLabel = isFeaturedSingle
        ? DateFormat('HH:mm · dd/MM').format(memory.time)
        : DateFormat('dd/MM').format(memory.time);

    return GestureDetector(
      onTap: () => _openFullscreenViewer(memory),
      onLongPress: () => _showCardActionsSheet(memory),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: colors.surfaceWarm,
          border: Border.all(
            color: colors.border.withValues(alpha: isDark ? 0.9 : 0.75),
          ),
          boxShadow: isDark
              ? const []
              : [
                  BoxShadow(
                    color: colors.primaryRose.withValues(alpha: 0.08),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(19),
          child: AspectRatio(
            aspectRatio: aspectRatio,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Hero(
                  tag: 'memory-${memory.id}',
                  child: _buildMemoryImage(
                    resolvedUrl: resolvedUrl,
                    colors: colors,
                    cacheWidth: isFeaturedSingle ? 1080 : 680,
                  ),
                ),
                // Soft bottom scrim for caption readability
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.45, 1.0],
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(
                            alpha: caption.isNotEmpty ? 0.68 : 0.22,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // Frosted date pill at top-left
                Positioned(
                  top: 10,
                  left: 10,
                  child: _FrostedGlassChip(
                    child: Text(
                      dateLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ),
                ),
                // Caption at bottom-left
                if (caption.isNotEmpty)
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: Text(
                      caption,
                      maxLines: isFeaturedSingle ? 2 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isFeaturedSingle ? 15 : 13,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                        shadows: const [
                          Shadow(
                            color: Color(0x55000000),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeedCard(
    MemoryResponse memory,
    LoveSyncColors colors,
    bool isDark,
  ) {
    final resolvedUrl = ApiConstants.resolveMediaUrl(memory.fileUrl);
    final caption = memory.description.trim();
    final timeLabel = DateFormat('HH:mm · dd/MM/yyyy').format(memory.time);

    return GestureDetector(
      onTap: () => _openFullscreenViewer(memory),
      onLongPress: () => _showCardActionsSheet(memory),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: colors.surfaceWarm,
          border: Border.all(
            color: colors.border.withValues(alpha: isDark ? 0.9 : 0.75),
          ),
          boxShadow: isDark
              ? const []
              : [
                  BoxShadow(
                    color: colors.primaryRose.withValues(alpha: 0.09),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(23),
          child: AspectRatio(
            aspectRatio: 4 / 4.4,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Hero(
                  tag: 'memory-${memory.id}',
                  child: _buildMemoryImage(
                    resolvedUrl: resolvedUrl,
                    colors: colors,
                    cacheWidth: 1080,
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.48, 1.0],
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(
                            alpha: caption.isNotEmpty ? 0.72 : 0.25,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // Top-left frosted timestamp chip
                Positioned(
                  top: 14,
                  left: 14,
                  child: _FrostedGlassChip(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 13,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          timeLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Top-right subtle more button
                Positioned(
                  top: 12,
                  right: 12,
                  child: GestureDetector(
                    onTap: () => _showCardActionsSheet(memory),
                    child: const _FrostedGlassChip(
                      padding: EdgeInsets.all(7),
                      child: Icon(
                        Icons.more_horiz_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                if (caption.isNotEmpty)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 16,
                    child: Text(
                      caption,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        height: 1.38,
                        shadows: [
                          Shadow(
                            color: Color(0x66000000),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMemoryImage({
    required String resolvedUrl,
    required LoveSyncColors colors,
    required int cacheWidth,
  }) {
    if (resolvedUrl.isEmpty) {
      return _buildImageFallback(colors);
    }

    return Image.network(
      resolvedUrl,
      fit: BoxFit.cover,
      cacheWidth: cacheWidth,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Container(
          color: colors.surfaceWarm,
          child: Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: colors.primaryRose.withValues(alpha: 0.7),
              ),
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) => _buildImageFallback(colors),
    );
  }

  Widget _buildImageFallback(LoveSyncColors colors) {
    return Container(
      color: colors.surfaceWarm,
      child: Center(
        child: Icon(
          Icons.image_outlined,
          size: 32,
          color: colors.inkMuted.withValues(alpha: 0.7),
        ),
      ),
    );
  }

  Widget _buildCameraFab(LoveSyncColors colors, bool isDark) {
    return Tooltip(
      message: 'Lưu kỷ niệm mới',
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: colors.loveGradient,
          shape: BoxShape.circle,
          border: isDark
              ? Border.all(
                  color: Colors.white.withValues(alpha: 0.16),
                  width: 1,
                )
              : null,
          boxShadow: isDark
              ? const []
              : [
                  BoxShadow(
                    color: colors.primaryRose.withValues(alpha: 0.34),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
        ),
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: _openShareMemory,
            child: const SizedBox(
              width: 56,
              height: 56,
              child: Icon(
                Icons.camera_alt_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FrostedGlassChip extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _FrostedGlassChip({
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.38),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.16),
              width: 0.8,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _MemoryFullscreenViewer extends StatefulWidget {
  final List<MemoryResponse> memories;
  final int initialIndex;
  final Future<bool> Function(MemoryResponse memory) onRequestDelete;

  const _MemoryFullscreenViewer({
    required this.memories,
    required this.initialIndex,
    required this.onRequestDelete,
  });

  @override
  State<_MemoryFullscreenViewer> createState() =>
      _MemoryFullscreenViewerState();
}

class _MemoryFullscreenViewerState extends State<_MemoryFullscreenViewer> {
  late final PageController _pageController;
  late List<MemoryResponse> _items;
  late int _currentIndex;
  bool _showChrome = true;

  @override
  void initState() {
    super.initState();
    _items = List<MemoryResponse>.from(widget.memories);
    _currentIndex = widget.initialIndex.clamp(0, _items.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _handleDeleteCurrent() async {
    if (_items.isEmpty) return;
    final current = _items[_currentIndex];
    final deleted = await widget.onRequestDelete(current);
    if (!deleted || !mounted) return;

    setState(() {
      _items.removeAt(_currentIndex);
      if (_items.isEmpty) {
        Navigator.of(context).pop();
        return;
      }
      if (_currentIndex >= _items.length) {
        _currentIndex = _items.length - 1;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) return const SizedBox.shrink();
    final current = _items[_currentIndex];
    final timeLabel = DateFormat('HH:mm · dd/MM/yyyy').format(current.time);
    final caption = current.description.trim();

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          GestureDetector(
            onTap: () => setState(() => _showChrome = !_showChrome),
            child: PageView.builder(
              controller: _pageController,
              itemCount: _items.length,
              onPageChanged: (index) => setState(() => _currentIndex = index),
              itemBuilder: (context, index) {
                final item = _items[index];
                final url = ApiConstants.resolveMediaUrl(item.fileUrl);
                return Center(
                  child: InteractiveViewer(
                    minScale: 1.0,
                    maxScale: 4.0,
                    child: Hero(
                      tag: 'memory-${item.id}',
                      child: Image.network(
                        url,
                        fit: BoxFit.contain,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.2,
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) =>
                            const Center(
                              child: Icon(
                                Icons.broken_image_outlined,
                                color: Colors.white54,
                                size: 48,
                              ),
                            ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Top Chrome
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              ignoring: !_showChrome,
              child: AnimatedOpacity(
                opacity: _showChrome ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.7),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.of(context).pop(),
                            child: const _FrostedGlassChip(
                              padding: EdgeInsets.all(10),
                              child: Icon(
                                Icons.close_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (_items.length > 1)
                            _FrostedGlassChip(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              child: Text(
                                '${_currentIndex + 1} / ${_items.length}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          const Spacer(),
                          GestureDetector(
                            onTap: _handleDeleteCurrent,
                            child: const _FrostedGlassChip(
                              padding: EdgeInsets.all(10),
                              child: Icon(
                                Icons.delete_outline_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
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

          // Bottom Caption & Timestamp Chrome
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              ignoring: !_showChrome,
              child: AnimatedOpacity(
                opacity: _showChrome ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.85),
                        Colors.black.withValues(alpha: 0.45),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _FrostedGlassChip(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.schedule_rounded,
                                  size: 13,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  timeLabel,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (caption.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 140),
                              child: SingleChildScrollView(
                                child: Text(
                                  caption,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    height: 1.45,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
