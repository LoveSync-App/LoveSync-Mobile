import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:lovesync_mobile/app_routes.dart';
import 'package:lovesync_mobile/core/constants/api_constants.dart';
import 'package:lovesync_mobile/core/network/dio_client.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';
import 'package:lovesync_mobile/fcm_initializer.dart';
import 'package:lovesync_mobile/features/discovery/data/datasources/discovery_remote_datasource.dart';
import 'package:lovesync_mobile/features/discovery/domain/entities/discovery_models.dart';
import 'package:lovesync_mobile/providers/auth_provider.dart';
import 'package:lovesync_mobile/shared/widgets/couple_shell_scaffold.dart';
import 'package:provider/provider.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

class MatchChatPage extends StatefulWidget {
  const MatchChatPage({
    super.key,
    required this.matchId,
    required this.partnerId,
    required this.partnerName,
    required this.partnerAvatar,
    required this.compatibilityScore,
    this.initialIcebreakers = const [],
  });

  final String matchId;
  final String partnerId;
  final String partnerName;
  final String partnerAvatar;
  final int compatibilityScore;
  final List<String> initialIcebreakers;

  @override
  State<MatchChatPage> createState() => _MatchChatPageState();
}

class _MatchChatPageState extends State<MatchChatPage> {
  late final DiscoveryRemoteDatasource _datasource;
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  final _imagePicker = ImagePicker();

  io.Socket? _socket;
  StreamSubscription<void>? _fcmSubscription;
  bool _isLoading = true;
  bool _isSending = false;
  bool _isUploadingImage = false;
  bool _isRequestingCouple = false;

  List<MatchMessageItem> _messages = const [];
  List<String> _icebreakers = const [];
  String? _coupleRequestBy;

  @override
  void initState() {
    super.initState();
    _datasource = DiscoveryRemoteDatasource(context.read<DioClient>().dio);
    _icebreakers = widget.initialIcebreakers;
    _loadMessages();
    _connectSocket();
    _fcmSubscription = FcmInitializer.onNotification.listen((_) {
      if (mounted) {
        _loadMessages();
      }
    });
  }

  Future<void> _loadMessages() async {
    try {
      final res = await _datasource.getMatchMessages(widget.matchId);
      if (!mounted) return;
      setState(() {
        _messages = res.messages;
        _icebreakers =
            res.aiIcebreakers.isNotEmpty ? res.aiIcebreakers : _icebreakers;
        _coupleRequestBy = res.coupleRequestBy;
        _isLoading = false;
      });
      _scrollToBottom();
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showSnack('Không tải được tin nhắn, vui lòng thử lại.');
    }
  }

  void _connectSocket() {
    final token = context.read<AuthProvider>().accessToken;
    if (token.isEmpty) return;

    final socket = io.io(
      '${ApiConstants.socketOrigin}/discovery',
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': token})
          .setQuery({'token': token})
          .setExtraHeaders({'Authorization': 'Bearer $token'})
          .disableAutoConnect()
          .enableForceNew()
          .build(),
    );

    socket.onConnect((_) {
      socket.emit('match:join', {'matchId': widget.matchId});
    });

    socket.on('discovery:ready', (_) {
      socket.emit('match:join', {'matchId': widget.matchId});
    });

    socket.on('match:new_message', (data) {
      if (!mounted || data is! Map) return;
      final incoming = MatchMessageItem.fromJson(
        Map<String, dynamic>.from(data),
      );
      if (incoming.matchId != widget.matchId) return;
      if (_messages.any((m) => m.id == incoming.id)) return;
      setState(() {
        _messages = [..._messages, incoming];
      });
      _scrollToBottom();
    });

    socket.on('match:couple_request', (data) {
      if (!mounted || data is! Map) return;
      final map = Map<String, dynamic>.from(data);
      if (map['matchId']?.toString() != widget.matchId) return;
      final sysRaw = map['systemMessage'];
      setState(() {
        _coupleRequestBy = map['coupleRequestBy']?.toString();
        if (sysRaw is Map) {
          final sysMsg = MatchMessageItem.fromJson(
            Map<String, dynamic>.from(sysRaw),
          );
          if (!_messages.any((m) => m.id == sysMsg.id)) {
            _messages = [..._messages, sysMsg];
          }
        }
      });
      _scrollToBottom();
    });

    socket.on('match:couple_upgraded', (data) {
      if (!mounted || data is! Map) return;
      if (data['matchId']?.toString() != widget.matchId) return;
      _handleUpgradedToCouple();
    });

    socket.connect();
    _socket = socket;
  }

  Future<void> _handleUpgradedToCouple() async {
    if (!mounted) return;
    HapticFeedback.heavyImpact();
    await CoupleShellScaffold.refreshCoupleState(context);
    CoupleShellScaffold.coupleChangedSignal.value++;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Chúc mừng hai bạn đã chính thức thành cặp đôi! 💕'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    context.go(AppRoutePaths.coupleHome);
  }

  @override
  void dispose() {
    _fcmSubscription?.cancel();
    _socket?.emit('match:leave', {'matchId': widget.matchId});
    _socket?.dispose();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendText([String? overrideText]) async {
    final text = (overrideText ?? _textController.text).trim();
    if (text.isEmpty || _isSending) return;
    if (overrideText == null) _textController.clear();

    setState(() => _isSending = true);
    try {
      final created = await _datasource.sendMatchMessage(
        matchId: widget.matchId,
        type: 'TEXT',
        content: text,
      );
      if (!mounted) return;
      if (!_messages.any((m) => m.id == created.id)) {
        setState(() => _messages = [..._messages, created]);
      }
      _scrollToBottom();
    } catch (_) {
      _showSnack('Gửi tin nhắn thất bại.');
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _sendImage() async {
    if (_isUploadingImage) return;
    final picked = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1280,
    );
    if (picked == null) return;

    setState(() => _isUploadingImage = true);
    try {
      final url = await _datasource.uploadPhoto(picked.path);
      if (!mounted || url.isEmpty) return;
      final created = await _datasource.sendMatchMessage(
        matchId: widget.matchId,
        type: 'IMAGE',
        imageUrl: url,
      );
      if (!mounted) return;
      if (!_messages.any((m) => m.id == created.id)) {
        setState(() => _messages = [..._messages, created]);
      }
      _scrollToBottom();
    } catch (_) {
      _showSnack('Gửi ảnh thất bại.');
    } finally {
      if (mounted) setState(() => _isUploadingImage = false);
    }
  }

  Future<void> _requestOfficialCouple() async {
    if (_isRequestingCouple) return;
    final partnerRequested = _coupleRequestBy == widget.partnerId;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final colors = ctx.loveColors;
        return AlertDialog(
          backgroundColor: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: colors.border),
          ),
          title: Text(
            partnerRequested
                ? 'Đồng ý chính thức ghép đôi? 💕'
                : 'Đề nghị chính thức ghép đôi? 💕',
            style: TextStyle(color: colors.ink, fontWeight: FontWeight.w800),
          ),
          content: Text(
            partnerRequested
                ? 'Bạn và ${widget.partnerName} sẽ mở không gian Couple Space (Đếm ngày yêu, Chat E2EE, Gọi video, Kỉ niệm, Lịch, Vị trí) và tự động ẩn hồ sơ Tìm bạn.'
                : 'Gửi lời đề nghị đến ${widget.partnerName}. Khi người ấy đồng ý, hai bạn sẽ chính thức chuyển sang không gian Couple Space riêng tư.',
            style: TextStyle(color: colors.inkMuted, height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text('Để sau', style: TextStyle(color: colors.inkMuted)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.primaryRose,
                shape: const StadiumBorder(),
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(
                partnerRequested ? 'Đồng ý ngay' : 'Gửi lời đề nghị',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isRequestingCouple = true);
    try {
      final res = await _datasource.requestOfficialCouple(widget.matchId);
      if (!mounted) return;
      if (res.upgraded) {
        await _handleUpgradedToCouple();
      } else {
        setState(() => _coupleRequestBy = res.coupleRequestBy);
        _showSnack('Đã gửi lời đề nghị ghép đôi tới ${widget.partnerName}!');
      }
    } catch (_) {
      _showSnack('Không thể gửi yêu cầu ghép đôi lúc này.');
    } finally {
      if (mounted) setState(() => _isRequestingCouple = false);
    }
  }

  Future<void> _confirmUnmatch() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final colors = ctx.loveColors;
        return AlertDialog(
          backgroundColor: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text('Hủy Match?', style: TextStyle(color: colors.ink)),
          content: Text(
            'Cuộc trò chuyện với ${widget.partnerName} sẽ đóng lại.',
            style: TextStyle(color: colors.inkMuted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text('Hủy', style: TextStyle(color: colors.inkMuted)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.dangerCrimson,
                shape: const StadiumBorder(),
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text(
                'Xác nhận hủy',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;
    try {
      await _datasource.unmatch(widget.matchId);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      _showSnack('Hủy match thất bại.');
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;
    final isPartnerRequesting = _coupleRequestBy == widget.partnerId;
    final isMeRequesting =
        _coupleRequestBy != null && _coupleRequestBy != widget.partnerId;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: colors.ink),
          onPressed: () => Navigator.of(context).pop(false),
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: colors.primaryRoseSoft,
              backgroundImage: widget.partnerAvatar.isNotEmpty
                  ? NetworkImage(widget.partnerAvatar)
                  : null,
              child: widget.partnerAvatar.isEmpty
                  ? Text(
                      widget.partnerName.isNotEmpty
                          ? widget.partnerName[0].toUpperCase()
                          : '?',
                      style: TextStyle(
                        color: colors.primaryRoseDeep,
                        fontWeight: FontWeight.w700,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.partnerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      color: colors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '✨ ${widget.compatibilityScore}% Hợp gu',
                    style: textTheme.labelSmall?.copyWith(
                      color: colors.primaryRose,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: TextButton.icon(
              style: TextButton.styleFrom(
                backgroundColor: colors.primaryRoseSoft,
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              ),
              onPressed: _isRequestingCouple ? null : _requestOfficialCouple,
              icon: Icon(
                Icons.favorite_rounded,
                size: 16,
                color: colors.primaryRoseDeep,
              ),
              label: Text(
                isPartnerRequesting ? 'Đồng ý' : 'Ghép đôi',
                style: textTheme.labelMedium?.copyWith(
                  color: colors.primaryRoseDeep,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert_rounded, color: colors.inkMuted),
            onSelected: (value) {
              if (value == 'unmatch') _confirmUnmatch();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'unmatch', child: Text('Hủy Match')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (isPartnerRequesting || isMeRequesting)
            _buildCoupleRequestBanner(
              colors,
              textTheme,
              isPartnerRequesting: isPartnerRequesting,
            ),
          Expanded(
            child: _isLoading
                ? Center(
                    child: CircularProgressIndicator(color: colors.primaryRose),
                  )
                : _messages.isEmpty
                    ? _buildIcebreakerEmptyState(colors, textTheme)
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 26, 16, 16),
                        itemCount: _messages.length,
                        itemBuilder: (_, idx) =>
                            _buildMessageBubble(_messages[idx], colors, textTheme),
                      ),
          ),
          _buildComposer(colors),
        ],
      ),
    );
  }

  Widget _buildCoupleRequestBanner(
    LoveSyncColors colors,
    TextTheme textTheme, {
    required bool isPartnerRequesting,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surfaceWarm,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          Icon(Icons.favorite_rounded, color: colors.primaryRose, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isPartnerRequesting
                  ? '${widget.partnerName} muốn chính thức ghép đôi cùng bạn 💕'
                  : 'Đang chờ ${widget.partnerName} xác nhận chính thức ghép đôi...',
              style: textTheme.bodySmall?.copyWith(
                color: colors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (isPartnerRequesting)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.primaryRose,
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                minimumSize: const Size(0, 34),
              ),
              onPressed: _isRequestingCouple ? null : _requestOfficialCouple,
              child: const Text(
                'Đồng ý',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildIcebreakerEmptyState(
    LoveSyncColors colors,
    TextTheme textTheme,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.primaryRoseSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.auto_awesome_rounded,
              color: colors.primaryRoseDeep,
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Gợi ý mở lời từ AI ✨',
            style: textTheme.titleMedium?.copyWith(
              color: colors.ink,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Chạm vào một câu bên dưới để bắt đầu trò chuyện tự nhiên cùng ${widget.partnerName}.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(color: colors.inkMuted),
          ),
          const SizedBox(height: 18),
          ..._icebreakers.map((line) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => _sendText(line),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: colors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          line,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.ink,
                            height: 1.35,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.send_rounded,
                        size: 18,
                        color: colors.primaryRose,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(
    MatchMessageItem msg,
    LoveSyncColors colors,
    TextTheme textTheme,
  ) {
    if (msg.type == 'SYSTEM') {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: colors.surfaceWarm,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: colors.border),
            ),
            child: Text(
              msg.content,
              style: textTheme.labelSmall?.copyWith(
                color: colors.primaryRoseDeep,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      );
    }

    final isMine = msg.senderId != widget.partnerId;
    final timeStr = DateFormat('HH:mm').format(msg.createdAt.toLocal());

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.74,
        ),
        padding: msg.type == 'IMAGE'
            ? const EdgeInsets.all(6)
            : const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: isMine ? colors.loveGradient : null,
          color: isMine ? null : colors.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(isMine ? 20 : 6),
            bottomRight: Radius.circular(isMine ? 6 : 20),
          ),
          border: isMine ? null : Border.all(color: colors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (msg.type == 'IMAGE' && msg.imageUrl.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  msg.imageUrl,
                  width: 210,
                  height: 210,
                  fit: BoxFit.cover,
                  cacheWidth: 500,
                ),
              )
            else
              Text(
                msg.content,
                style: textTheme.bodyMedium?.copyWith(
                  color: isMine ? Colors.white : colors.ink,
                  height: 1.35,
                ),
              ),
            const SizedBox(height: 4),
            Text(
              timeStr,
              style: textTheme.labelSmall?.copyWith(
                fontSize: 10,
                color: isMine
                    ? Colors.white.withValues(alpha: 0.78)
                    : colors.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComposer(LoveSyncColors colors) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: Row(
          children: [
            IconButton(
              onPressed: _isUploadingImage ? null : _sendImage,
              icon: _isUploadingImage
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colors.primaryRose,
                      ),
                    )
                  : Icon(
                      Icons.add_photo_alternate_rounded,
                      color: colors.primaryRose,
                    ),
            ),
            Expanded(
              child: TextField(
                controller: _textController,
                style: TextStyle(color: colors.ink),
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendText(),
                decoration: InputDecoration(
                  hintText: 'Nhắn gì đó thật dễ thương...',
                  hintStyle: TextStyle(color: colors.inkMuted),
                  filled: true,
                  fillColor: colors.background,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide(color: colors.border),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _isSending ? null : () => _sendText(),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: colors.loveGradient,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.send_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
