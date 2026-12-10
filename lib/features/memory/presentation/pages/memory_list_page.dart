import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lovesync_mobile/app_routes.dart';
import 'package:lovesync_mobile/core/network/dio_client.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';
import 'package:lovesync_mobile/features/memory/data/datasources/memory_remote_datasource.dart';
import 'package:lovesync_mobile/features/memory/data/repositories/memory_repository_impl.dart';
import 'package:lovesync_mobile/features/memory/domain/entities/memory_response.dart';
import 'package:lovesync_mobile/features/memory/domain/usecases/delete_memory.dart';
import 'package:lovesync_mobile/features/memory/domain/usecases/get_all_memories.dart';
import 'package:provider/provider.dart';
import 'package:skeletonizer/skeletonizer.dart';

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

  Future<void> _refreshMemories() {
    return _fetchMemories(showLoading: false);
  }

  Future<void> _openShareMemory() async {
    final created = await context.push<bool>(AppRoutePaths.memoryCreate);
    if (created == true && mounted) {
      await _fetchMemories(showLoading: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: _isLoading
          ? Skeletonizer(
              enabled: _isLoading,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                itemCount: 3,
                itemBuilder: (context, index) => _buildMemoryItem(
                  MemoryResponse(
                    id: 'skeleton-$index',
                    fileUrl: '',
                    description: 'Khoảnh khắc đáng nhớ của hai bạn',
                    time: DateTime.now(),
                  ),
                ),
              ),
            )
          : Stack(
              children: [
                RefreshIndicator(
                  color: colors.primaryRose,
                  onRefresh: _refreshMemories,
                  child: memories.isEmpty
                      ? CustomScrollView(
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          slivers: [
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 32,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 82,
                                        height: 82,
                                        decoration: BoxDecoration(
                                          color: colors.primaryRoseSoft,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          Icons.photo_library_outlined,
                                          size: 38,
                                          color: colors.primaryRose,
                                        ),
                                      ),
                                      const SizedBox(height: 18),
                                      Text(
                                        'Chưa có kỷ niệm nào',
                                        style: textTheme.titleLarge?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Hãy chụp khoảnh khắc đầu tiên để bắt đầu cuốn nhật ký ảnh của hai bạn.',
                                        textAlign: TextAlign.center,
                                        style: textTheme.bodyMedium,
                                      ),
                                      const SizedBox(height: 22),
                                      DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: colors.loveGradient,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: FilledButton.icon(
                                          onPressed: _openShareMemory,
                                          style: FilledButton.styleFrom(
                                            backgroundColor: Colors.transparent,
                                            shadowColor: Colors.transparent,
                                            minimumSize: const Size(0, 48),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 22,
                                            ),
                                          ),
                                          icon: const Icon(
                                            Icons.camera_alt_rounded,
                                            size: 18,
                                          ),
                                          label: const Text(
                                            'Lưu kỷ niệm đầu tiên',
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          itemCount: memories.length,
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                          itemBuilder: (context, index) {
                            final currentItem = memories[index];
                            final localTime = currentItem.time.toLocal();

                            bool isFirstInMonth = false;
                            if (index == 0) {
                              isFirstInMonth = true;
                            } else {
                              final prevLocal = memories[index - 1].time
                                  .toLocal();
                              if (localTime.month != prevLocal.month ||
                                  localTime.year != prevLocal.year) {
                                isFirstInMonth = true;
                              }
                            }

                            return Stack(
                              children: [
                                Positioned(
                                  top: index == 0 ? 30 : 0,
                                  bottom: index == memories.length - 1
                                      ? 100
                                      : 0,
                                  left: 27,
                                  child: Container(
                                    width: 2,
                                    color: colors.border,
                                  ),
                                ),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(
                                      width: 56,
                                      child: Padding(
                                        padding: const EdgeInsets.only(top: 10),
                                        child: Center(
                                          child: isFirstInMonth
                                              ? _buildMonthYearNode(
                                                  localTime,
                                                  colors,
                                                  isDark,
                                                )
                                              : _buildDotNode(colors),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: _buildMemoryItem(currentItem),
                                    ),
                                  ],
                                ),
                              ],
                            );
                          },
                        ),
                ),
                // Floating Rose Gradient Camera Pill
                if (memories.isNotEmpty)
                  Positioned(
                    bottom: 16,
                    right: 16,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: colors.loveGradient,
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: isDark
                            ? const []
                            : [
                                BoxShadow(
                                  color: colors.primaryRose.withValues(
                                    alpha: 0.30,
                                  ),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: _openShareMemory,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 13,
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
                                  'Lưu kỷ niệm',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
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
    );
  }

  Widget _buildMonthYearNode(
    DateTime date,
    LoveSyncColors colors,
    bool isDark,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildMonthNode(date, colors, isDark),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: colors.border),
          ),
          child: Text(
            date.year.toString(),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: colors.primaryRoseDeep,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMonthNode(DateTime date, LoveSyncColors colors, bool isDark) {
    const monthVn = [
      'T1',
      'T2',
      'T3',
      'T4',
      'T5',
      'T6',
      'T7',
      'T8',
      'T9',
      'T10',
      'T11',
      'T12',
    ];
    final monthText = monthVn[date.month - 1];
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        gradient: colors.loveGradient,
        shape: BoxShape.circle,
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: colors.primaryRose.withValues(alpha: 0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      alignment: Alignment.center,
      child: Text(
        monthText,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildDotNode(LoveSyncColors colors) {
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        color: colors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: colors.primaryRose, width: 3),
      ),
    );
  }

  Widget _buildMemoryItem(MemoryResponse item) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: item.fileUrl.isEmpty ? null : () => _openMemoryImage(item),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: item.fileUrl.isEmpty
                  ? Container(
                      width: double.infinity,
                      height: 196,
                      color: colors.surfaceWarm,
                    )
                  : Image.network(
                      item.fileUrl,
                      height: 196,
                      width: double.infinity,
                      cacheWidth: 600,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        width: double.infinity,
                        height: 196,
                        color: colors.surfaceWarm,
                        child: Icon(
                          Icons.broken_image_outlined,
                          color: colors.inkMuted,
                        ),
                      ),
                    ),
            ),
          ),
          if (item.description.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                item.description,
                style: textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceWarm,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      size: 13,
                      color: colors.inkMuted,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      DateFormat(
                        'HH:mm · dd/MM/yyyy',
                      ).format(item.time.toLocal()),
                      style: textTheme.labelSmall?.copyWith(
                        color: colors.inkMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: _isDeleting
                    ? null
                    : () => _confirmDeleteMemory(item),
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.delete_outline_rounded, size: 19),
                color: colors.dangerCrimson,
                tooltip: 'Xóa kỷ niệm',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteMemory(MemoryResponse item) async {
    final colors = context.loveColors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text('Xóa kỷ niệm?'),
          content: const Text(
            'Kỷ niệm sẽ bị xóa vĩnh viễn và không thể khôi phục.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text('Hủy', style: TextStyle(color: colors.inkMuted)),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: colors.dangerCrimson,
                minimumSize: const Size(0, 40),
              ),
              child: const Text('Xóa'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await _deleteMemory(item);
    }
  }

  Future<void> _deleteMemory(MemoryResponse item) async {
    if (_isDeleting) return;

    setState(() => _isDeleting = true);
    try {
      await _deleteMemoryUsecase.call(memoryId: item.id);
      if (mounted) {
        setState(() {
          memories.removeWhere((memory) => memory.id == item.id);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Xóa kỷ niệm thành công'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi khi xóa kỷ niệm: ${e.message}'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isDeleting = false);
      }
    }
  }

  void _openMemoryImage(MemoryResponse item) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black,
      builder: (dialogContext) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4,
                child: Image.network(
                  item.fileUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white,
                    size: 52,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: SafeArea(
                child: IconButton.filled(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  icon: const Icon(Icons.close_rounded),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ),
            if (item.description.isNotEmpty)
              Positioned(
                left: 20,
                right: 20,
                bottom: 24,
                child: SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      item.description,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        height: 1.4,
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
}
