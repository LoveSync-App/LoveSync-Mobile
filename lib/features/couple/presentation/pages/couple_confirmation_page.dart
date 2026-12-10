import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lovesync_mobile/core/network/dio_client.dart';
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
  bool isLoading = false;

  List<Invitation> invitations = [];

  late final GetInvitationPending _getInvitationPending;
  late final PatchAcceptInvitation _patchAcceptInvitation;
  late final PatchRejectInvitation _patchRejectInvitation;

  @override
  void initState() {
    super.initState();

    _getInvitationPending = GetInvitationPending(
      CoupleRepositoryImpl(
        CoupleRemoteDatasource(context.read<DioClient>().dio),
      ),
    );

    _patchAcceptInvitation = PatchAcceptInvitation(
      CoupleRepositoryImpl(
        CoupleRemoteDatasource(context.read<DioClient>().dio),
      ),
    );

    _patchRejectInvitation = PatchRejectInvitation(
      CoupleRepositoryImpl(
        CoupleRemoteDatasource(context.read<DioClient>().dio),
      ),
    );

    _fetchInvitations();
  }

  Future<void> _fetchInvitations() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
    });

    try {
      final result = await _getInvitationPending();
      if (!mounted) return;
      setState(() {
        invitations = result;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        invitations = [];
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Thông Báo',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: Colors.pink,
          ),
        ),
        centerTitle: true,
      ),
      body: RefreshIndicator(
        onRefresh: _fetchInvitations,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.only(bottom: 20),
          children: [
            if (isLoading && invitations.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  children: const [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text('Đang tải thông báo...'),
                  ],
                ),
              )
            else if (invitations.isEmpty)
              SizedBox(
                height: MediaQuery.of(context).size.height * 0.7,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.notifications_off,
                        size: 80,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Không có lời mời nào',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...invitations.map((invitation) => _buildContent(invitation)),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(Invitation invitation) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.3),
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 50,
                backgroundImage: NetworkImage(invitation.partnerAvatar),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      invitation.partnerName,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Đã chấp nhận lời mời kết đôi của bạn!',
                      style: TextStyle(fontSize: 16),
                      softWrap: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () async {
                    try {
                      await _patchRejectInvitation.call(
                        invitation.invitationId,
                      );
                      _fetchInvitations();
                    } on DioException catch (e) {
                      if (!mounted) return;
                      if (e.response?.statusCode == 400) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Lời mời đã hết hạn')),
                        );
                        _fetchInvitations();
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Đã có lỗi xảy ra')),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey.shade500,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Từ Chối'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () async {
                    try {
                      await _patchAcceptInvitation.call(
                        invitation.invitationId,
                      );
                      if (mounted) {
                        context.pop(true);
                      }
                    } on DioException catch (e) {
                      if (!mounted) return;
                      if (e.response?.statusCode == 400) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Lời mời đã hết hạn')),
                        );
                        _fetchInvitations();
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Đã có lỗi xảy ra')),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.pink,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Đồng Ý'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
