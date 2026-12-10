import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lovesync_mobile/core/network/dio_client.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';
import 'package:lovesync_mobile/features/couple/data/datasources/couple_remote_datasource.dart';
import 'package:lovesync_mobile/features/couple/data/repositories/couple_repository_impl.dart';
import 'package:lovesync_mobile/features/couple/domain/entities/invitation.dart';
import 'package:lovesync_mobile/features/couple/domain/usecases/get_invitation_pending.dart';
import 'package:lovesync_mobile/features/couple/domain/usecases/patch_accept_invitation.dart';
import 'package:lovesync_mobile/features/couple/domain/usecases/patch_reject_invitation.dart';
import 'package:provider/provider.dart';

class CoupleConfirmationPage extends StatefulWidget {
  const CoupleConfirmationPage({super.key});

  @override
  State<StatefulWidget> createState() => _CoupleConfirmationPageState();
}

class _CoupleConfirmationPageState extends State<CoupleConfirmationPage> {
  bool _isLoading = false;
  String? _processingInvitationId;
  List<Invitation> _invitations = [];

  late final GetInvitationPending _getInvitationPending;
  late final PatchAcceptInvitation _patchAcceptInvitation;
  late final PatchRejectInvitation _patchRejectInvitation;

  @override
  void initState() {
    super.initState();

    final repo = CoupleRepositoryImpl(
      CoupleRemoteDatasource(context.read<DioClient>().dio),
    );
    _getInvitationPending = GetInvitationPending(repo);
    _patchAcceptInvitation = PatchAcceptInvitation(repo);
    _patchRejectInvitation = PatchRejectInvitation(repo);

    _fetchInvitations();
  }

  Future<void> _fetchInvitations() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final result = await _getInvitationPending();
      if (!mounted) return;
      setState(() => _invitations = result);
    } catch (_) {
      if (!mounted) return;
      setState(() => _invitations = []);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleReject(Invitation invitation) async {
    if (_processingInvitationId != null) return;
    setState(() => _processingInvitationId = invitation.invitationId);
    try {
      await _patchRejectInvitation.call(invitation.invitationId);
      if (mounted) {
        _showMessage('Đã từ chối lời mời ghép đôi.');
        await _fetchInvitations();
      }
    } on DioException catch (e) {
      if (!mounted) return;
      if (e.response?.statusCode == 400) {
        _showMessage('Lời mời đã hết hạn.');
        await _fetchInvitations();
      } else {
        _showMessage('Đã có lỗi xảy ra. Vui lòng thử lại.');
      }
    } finally {
      if (mounted) setState(() => _processingInvitationId = null);
    }
  }

  Future<void> _handleAccept(Invitation invitation) async {
    if (_processingInvitationId != null) return;
    setState(() => _processingInvitationId = invitation.invitationId);
    try {
      await _patchAcceptInvitation.call(invitation.invitationId);
      if (mounted) {
        context.pop(true);
      }
    } on DioException catch (e) {
      if (!mounted) return;
      if (e.response?.statusCode == 400) {
        _showMessage('Lời mời đã hết hạn.');
        await _fetchInvitations();
      } else {
        _showMessage('Đã có lỗi xảy ra. Vui lòng thử lại.');
      }
    } finally {
      if (mounted) setState(() => _processingInvitationId = null);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thông báo'),
        centerTitle: true,
        scrolledUnderElevation: 0,
      ),
      body: RefreshIndicator(
        color: colors.primaryRose,
        onRefresh: _fetchInvitations,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            if (_isLoading && _invitations.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 64),
                child: Column(
                  children: [
                    CircularProgressIndicator(color: colors.primaryRose),
                    const SizedBox(height: 14),
                    Text(
                      'Đang tải lời mời...',
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ),
              )
            else if (_invitations.isEmpty)
              SizedBox(
                height: MediaQuery.of(context).size.height * 0.65,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(
                          color: colors.primaryRoseSoft,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.notifications_none_rounded,
                          size: 36,
                          color: colors.primaryRose,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Chưa có lời mời nào',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Khi người ấy gửi lời mời ghép đôi,\nthông báo sẽ hiển thị tại đây.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'Lời mời ghép đôi (${_invitations.length})',
                  style: textTheme.labelLarge?.copyWith(
                    color: colors.inkMuted,
                  ),
                ),
              ),
              ..._invitations.map(
                (invitation) => _buildInvitationCard(
                  invitation: invitation,
                  colors: colors,
                  textTheme: textTheme,
                  isDark: isDark,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInvitationCard({
    required Invitation invitation,
    required LoveSyncColors colors,
    required TextTheme textTheme,
    required bool isDark,
  }) {
    final isBusy = _processingInvitationId == invitation.invitationId;
    final trimmedName = invitation.partnerName.trim();
    final initial = trimmedName.isNotEmpty
        ? trimmedName.characters.first.toUpperCase()
        : '?';
    final hasAvatar = invitation.partnerAvatar.trim().isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.border),
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: colors.primaryRose.withValues(alpha: 0.06),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: colors.primaryRose.withValues(alpha: 0.45),
                        width: 1.8,
                      ),
                    ),
                    child: ClipOval(
                      child: hasAvatar
                          ? Image.network(
                              invitation.partnerAvatar,
                              fit: BoxFit.cover,
                              cacheWidth: 180,
                              errorBuilder: (_, _, _) =>
                                  _avatarFallback(colors, initial),
                            )
                          : _avatarFallback(colors, initial),
                    ),
                  ),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        gradient: colors.loveGradient,
                        shape: BoxShape.circle,
                        border: Border.all(color: colors.surface, width: 2),
                      ),
                      child: const Icon(
                        Icons.favorite_rounded,
                        size: 11,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trimmedName.isEmpty ? 'Người ấy' : trimmedName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Đã gửi cho bạn lời mời ghép đôi',
                      style: textTheme.bodyMedium?.copyWith(
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: isBusy ? null : () => _handleReject(invitation),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.inkMuted,
                    side: BorderSide(color: colors.border),
                    shape: const StadiumBorder(),
                    minimumSize: const Size(0, 44),
                  ),
                  child: const Text('Từ chối'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: colors.loveGradient,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: FilledButton(
                    onPressed: isBusy ? null : () => _handleAccept(invitation),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      minimumSize: const Size(0, 44),
                    ),
                    child: isBusy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Đồng ý'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _avatarFallback(LoveSyncColors colors, String initial) {
    return Container(
      color: colors.primaryRoseSoft,
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: colors.primaryRoseDeep,
        ),
      ),
    );
  }
}
