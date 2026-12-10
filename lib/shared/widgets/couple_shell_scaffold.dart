import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lovesync_mobile/app_routes.dart';
import 'package:lovesync_mobile/core/network/dio_client.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';
import 'package:lovesync_mobile/features/couple/data/datasources/couple_remote_datasource.dart';
import 'package:lovesync_mobile/features/couple/data/repositories/couple_repository_impl.dart';
import 'package:lovesync_mobile/features/couple/domain/usecases/get_invitation_pending.dart';
import 'package:lovesync_mobile/features/couple/domain/usecases/get_my_couple.dart';
import 'package:lovesync_mobile/fcm_initializer.dart';
import 'package:provider/provider.dart';
import 'package:skeletonizer/skeletonizer.dart';

class CoupleShellScaffold extends StatefulWidget {
  final StatefulNavigationShell navigationShell;

  const CoupleShellScaffold({super.key, required this.navigationShell});

  static Future<void> refreshCoupleState(BuildContext context) async {
    final state = context.findAncestorStateOfType<_CoupleShellScaffoldState>();
    if (state != null) {
      await state._fetchCoupleData();
      await state._fetchPendingInvitations();
    }
  }

  static bool isCoupleActive(BuildContext context) {
    return context
            .findAncestorStateOfType<_CoupleShellScaffoldState>()
            ?.isCouple ??
        false;
  }

  @override
  State<StatefulWidget> createState() => _CoupleShellScaffoldState();
}

class _CoupleShellScaffoldState extends State<CoupleShellScaffold>
    with WidgetsBindingObserver {
  late final GetMyCouple _getMyCouple;
  late final GetInvitationPending _getInvitationPending;
  late final StreamSubscription<void> _notificationSubscription;
  bool isLoading = false;
  bool isCouple = true;
  int pendingInvitationCount = 0;
  bool hasPendingNotification = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final repository = CoupleRepositoryImpl(
      CoupleRemoteDatasource(context.read<DioClient>().dio),
    );
    _getMyCouple = GetMyCouple(repository);
    _getInvitationPending = GetInvitationPending(repository);
    _fetchCoupleData();
    _fetchPendingInvitations();
    _notificationSubscription = FcmInitializer.onNotification.listen((_) {
      setState(() {
        hasPendingNotification = true;
      });
    });
  }

  Future<void> _fetchCoupleData() async {
    try {
      if (mounted) {
        setState(() => isLoading = true);
      }
      await _getMyCouple();
      if (mounted) {
        setState(() => isCouple = true);
      }
    } on DioException catch (e) {
      if (!mounted) return;
      if (e.response?.statusCode == 404) {
        setState(() => isCouple = false);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi khi lấy thông tin cặp đôi'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> _fetchPendingInvitations() async {
    try {
      final invitations = await _getInvitationPending();
      if (mounted) {
        setState(() => pendingInvitationCount = invitations.length);
      }
    } catch (_) {
      if (mounted) {
        setState(() => pendingInvitationCount = 0);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _notificationSubscription.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      _fetchPendingInvitations();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;
    final selectedIndex = _getSelectedIndex();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final navItems = <_ShellNavItem>[
      const _ShellNavItem(
        icon: Icons.favorite_outline_rounded,
        activeIcon: Icons.favorite_rounded,
        label: 'Trang Chủ',
      ),
      if (isCouple) ...const [
        _ShellNavItem(
          icon: Icons.photo_library_outlined,
          activeIcon: Icons.photo_library_rounded,
          label: 'Kỉ Niệm',
        ),
        _ShellNavItem(
          icon: Icons.calendar_month_outlined,
          activeIcon: Icons.calendar_month_rounded,
          label: 'Lịch',
        ),
      ],
      const _ShellNavItem(
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        label: 'Cá Nhân',
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: 20,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                gradient: colors.loveGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.favorite_rounded,
                size: 16,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'LoveSync',
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
          ],
        ),
        actions: [
          if (isCouple)
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: Material(
                color: colors.primaryRoseSoft,
                shape: const StadiumBorder(),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () => context.push(AppRoutePaths.chat),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 18,
                          color: colors.primaryRoseDeep,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Nhắn tin',
                          style: textTheme.labelLarge?.copyWith(
                            color: colors.primaryRoseDeep,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (!isCouple)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: colors.surface,
                  side: BorderSide(color: colors.border),
                  minimumSize: const Size(44, 44),
                ),
                onPressed: () async {
                  final accepted = await context.push<bool>(
                    AppRoutePaths.coupleInvitations,
                  );
                  if (mounted) {
                    setState(() => hasPendingNotification = false);
                  }
                  await _fetchPendingInvitations();
                  if (accepted != true || !mounted) return;

                  await _fetchCoupleData();
                  if (mounted) {
                    widget.navigationShell.goBranch(
                      RouterIndex.home,
                      initialLocation: true,
                    );
                  }
                },
                icon: pendingInvitationCount > 0 || hasPendingNotification
                    ? Badge(
                        label: Text(
                          pendingInvitationCount > 1
                              ? pendingInvitationCount.toString()
                              : '1',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        backgroundColor: colors.dangerCrimson,
                        child: Icon(
                          Icons.notifications_active_outlined,
                          color: colors.ink,
                        ),
                      )
                    : Icon(Icons.notifications_none_rounded, color: colors.ink),
              ),
            ),
        ],
      ),
      body: widget.navigationShell,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
          child: Skeletonizer(
            enabled: isLoading,
            child: Container(
              height: 68,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: colors.border, width: 1),
                boxShadow: isDark
                    ? null
                    : [
                        BoxShadow(
                          color: colors.ink.withValues(alpha: 0.06),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
              ),
              child: Row(
                children: List.generate(navItems.length, (index) {
                  final item = navItems[index];
                  final isSelected = index == selectedIndex;
                  return Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () => _onDestinationSelected(index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        height: 54,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? colors.primaryRoseSoft
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              isSelected ? item.activeIcon : item.icon,
                              size: 22,
                              color: isSelected
                                  ? colors.primaryRose
                                  : colors.inkMuted,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelSmall?.copyWith(
                                fontSize: 11,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? colors.primaryRoseDeep
                                    : colors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _onDestinationSelected(int uiIndex) {
    int routerIndex = uiIndex;
    if (!isCouple) {
      if (uiIndex == 1) {
        routerIndex = RouterIndex.profile;
      }
    } else {
      routerIndex = uiIndex;
    }

    widget.navigationShell.goBranch(
      routerIndex,
      initialLocation: routerIndex == widget.navigationShell.currentIndex,
    );
  }

  int _getSelectedIndex() {
    final int currentRouterIndex = widget.navigationShell.currentIndex;

    if (!isCouple) {
      if (currentRouterIndex == RouterIndex.profile) {
        return 1;
      }
      if (currentRouterIndex != RouterIndex.home) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !isCouple) {
            widget.navigationShell.goBranch(RouterIndex.home);
          }
        });
      }
      return 0;
    }

    return currentRouterIndex.clamp(0, RouterIndex.profile);
  }
}

class RouterIndex {
  static const int home = 0;
  static const int memories = 1;
  static const int calendar = 2;
  static const int profile = 3;
}

class _ShellNavItem {
  const _ShellNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
}
