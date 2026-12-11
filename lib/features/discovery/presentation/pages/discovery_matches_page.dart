import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lovesync_mobile/core/network/dio_client.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';
import 'package:lovesync_mobile/features/discovery/data/datasources/discovery_remote_datasource.dart';
import 'package:lovesync_mobile/features/discovery/domain/entities/discovery_models.dart';
import 'package:lovesync_mobile/features/discovery/presentation/pages/match_chat_page.dart';
import 'package:lovesync_mobile/features/discovery/presentation/widgets/discovery_sheets.dart';
import 'package:provider/provider.dart';

class DiscoveryMatchesPage extends StatefulWidget {
  const DiscoveryMatchesPage({super.key, this.myAvatar = ''});

  final String myAvatar;

  @override
  State<DiscoveryMatchesPage> createState() => _DiscoveryMatchesPageState();
}

class _DiscoveryMatchesPageState extends State<DiscoveryMatchesPage> {
  late final DiscoveryRemoteDatasource _datasource;

  bool _isLoading = true;
  List<LikeReceivedItem> _likesReceived = const [];
  List<MatchSummary> _matches = const [];

  @override
  void initState() {
    super.initState();
    _datasource = DiscoveryRemoteDatasource(context.read<DioClient>().dio);
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _datasource.getLikesReceived(),
        _datasource.getMatches(),
      ]);
      if (!mounted) return;
      setState(() {
        _likesReceived = results[0] as List<LikeReceivedItem>;
        _matches = results[1] as List<MatchSummary>;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không tải được danh sách Match lúc này.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _likeBack(LikeReceivedItem item) async {
    HapticFeedback.mediumImpact();
    try {
      final res = await _datasource.swipe(
        targetUserId: item.userId,
        action: 'LIKE',
      );
      if (!mounted) return;
      await _loadData();
      if (!mounted) return;
      if (res.matched && res.match != null) {
        final openChat = await showDialog<bool>(
          context: context,
          builder: (_) => MatchCelebrationDialog(
            match: res.match!,
            myAvatar: widget.myAvatar,
          ),
        );
        if (openChat == true && mounted) {
          await _openChat(
            matchId: res.match!.id,
            partnerId: res.match!.partnerId,
            partnerName: res.match!.partnerName,
            partnerAvatar: res.match!.partnerAvatar,
            compatibilityScore: res.match!.compatibilityScore,
            icebreakers: res.match!.aiIcebreakers,
          );
        }
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không thể thích lại lúc này.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openChat({
    required String matchId,
    required String partnerId,
    required String partnerName,
    required String partnerAvatar,
    required int compatibilityScore,
    required List<String> icebreakers,
  }) async {
    await Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => MatchChatPage(
          matchId: matchId,
          partnerId: partnerId,
          partnerName: partnerName,
          partnerAvatar: partnerAvatar,
          compatibilityScore: compatibilityScore,
          initialIcebreakers: icebreakers,
        ),
      ),
    );
    if (mounted) {
      await _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.background,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: colors.ink),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Hợp gu & Trò chuyện',
          style: textTheme.titleMedium?.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(color: colors.primaryRose),
            )
          : RefreshIndicator(
              color: colors.primaryRose,
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  if (_likesReceived.isNotEmpty) ...[
                    Row(
                      children: [
                        Text(
                          'Ai đã thích bạn',
                          style: textTheme.titleSmall?.copyWith(
                            color: colors.ink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.primaryRoseSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${_likesReceived.length}',
                            style: textTheme.labelSmall?.copyWith(
                              color: colors.primaryRoseDeep,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 196,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _likesReceived.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (_, idx) => _buildLikeCard(
                          _likesReceived[idx],
                          colors,
                          textTheme,
                          isDark,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                  ],
                  Text(
                    'Trò chuyện làm quen (${_matches.length})',
                    style: textTheme.titleSmall?.copyWith(
                      color: colors.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (_matches.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: colors.border),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 40,
                            color: colors.primaryRose,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Chưa có cuộc trò chuyện nào',
                            style: textTheme.titleSmall?.copyWith(
                              color: colors.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Quay lại khám phá và quẹt phải những người hợp gu để bắt đầu nhé!',
                            textAlign: TextAlign.center,
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ..._matches.map(
                      (m) => _buildMatchTile(m, colors, textTheme, isDark),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildLikeCard(
    LikeReceivedItem item,
    LoveSyncColors colors,
    TextTheme textTheme,
    bool isDark,
  ) {
    return Container(
      width: 146,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.border),
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: colors.ink.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(21),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  item.avatar.isNotEmpty
                      ? Image.network(
                          item.avatar,
                          fit: BoxFit.cover,
                          cacheWidth: 320,
                        )
                      : Container(
                          color: colors.surfaceWarm,
                          alignment: Alignment.center,
                          child: Text(
                            item.name.isNotEmpty
                                ? item.name[0].toUpperCase()
                                : '?',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              color: colors.primaryRoseDeep,
                            ),
                          ),
                        ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        gradient: colors.loveGradient,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${item.compatibilityScore}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item.name}, ${item.age}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelLarge?.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  height: 32,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors.primaryRose,
                      padding: EdgeInsets.zero,
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () => _likeBack(item),
                    icon: const Icon(
                      Icons.favorite_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                    label: const Text(
                      'Thích lại',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMatchTile(
    MatchSummary m,
    LoveSyncColors colors,
    TextTheme textTheme,
    bool isDark,
  ) {
    final hasCoupleInvite = m.coupleRequestBy == m.partnerId;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _openChat(
            matchId: m.id,
            partnerId: m.partnerId,
            partnerName: m.partnerName,
            partnerAvatar: m.partnerAvatar,
            compatibilityScore: m.compatibilityScore,
            icebreakers: m.aiIcebreakers,
          ),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: hasCoupleInvite ? colors.primaryRose : colors.border,
              ),
              boxShadow: isDark
                  ? const []
                  : [
                      BoxShadow(
                        color: colors.ink.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: colors.primaryRoseSoft,
                  backgroundImage: m.partnerAvatar.isNotEmpty
                      ? NetworkImage(m.partnerAvatar)
                      : null,
                  child: m.partnerAvatar.isEmpty
                      ? Text(
                          m.partnerName.isNotEmpty
                              ? m.partnerName[0].toUpperCase()
                              : '?',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: colors.primaryRoseDeep,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              m.partnerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleSmall?.copyWith(
                                color: colors.ink,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.primaryRoseSoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '✨ ${m.compatibilityScore}%',
                              style: textTheme.labelSmall?.copyWith(
                                color: colors.primaryRoseDeep,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        hasCoupleInvite
                            ? '💕 Muốn chính thức ghép đôi cùng bạn'
                            : (m.lastMessagePreview.isNotEmpty
                                ? m.lastMessagePreview
                                : 'Bấm để xem 3 câu mở lời từ AI ✨'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: hasCoupleInvite
                              ? colors.primaryRoseDeep
                              : colors.inkMuted,
                          fontWeight: hasCoupleInvite
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right_rounded,
                  color: colors.inkMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
