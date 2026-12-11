import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lovesync_mobile/app_routes.dart';
import 'package:lovesync_mobile/core/network/dio_client.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';
import 'package:lovesync_mobile/features/couple/data/datasources/couple_remote_datasource.dart';
import 'package:lovesync_mobile/features/couple/data/repositories/couple_repository_impl.dart';
import 'package:lovesync_mobile/features/couple/domain/usecases/get_partner_by_code.dart';
import 'package:lovesync_mobile/features/couple/domain/usecases/get_my_couple_code.dart';
import 'package:lovesync_mobile/features/user/data/datasources/user_remote_datasource.dart';
import 'package:lovesync_mobile/features/user/data/repositories/user_repository_impl.dart';
import 'package:lovesync_mobile/features/user/domain/usecases/get_user_info.dart';
import 'package:lovesync_mobile/shared/widgets/couple_shell_scaffold.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

class CoupleCodePage extends StatefulWidget {
  const CoupleCodePage({super.key});

  @override
  State<StatefulWidget> createState() => _CoupleCodePageState();
}

class _CoupleCodePageState extends State<CoupleCodePage> {
  late final GetMyCoupleCode _getMyCoupleCode;
  late final GetPartnerByCode _getPartnerByCode;
  late final GetUserInfo _getUserInfo;
  late final ScrollController _scrollController;
  final TextEditingController _manualCodeController = TextEditingController();
  final GlobalKey _shareButtonKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    final dio = context.read<DioClient>().dio;
    final coupleRepository = CoupleRepositoryImpl(CoupleRemoteDatasource(dio));
    _getMyCoupleCode = GetMyCoupleCode(coupleRepository);
    _getPartnerByCode = GetPartnerByCode(coupleRepository);
    _getUserInfo = GetUserInfo(UserRepositoryImpl(UserRemoteDatasource(dio)));

    fetchCoupleCode();
  }

  String code = ""; // Late có được gắn giá trị k
  bool isLoading = false;

  Future<void> fetchCoupleCode() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
    });

    try {
      final coupleCode = await _getMyCoupleCode.call();
      if (!mounted) return;

      setState(() {
        code = coupleCode.code;
      });
      
      // Refresh shell scaffold state to update pending invitations in bell icon
      if (mounted) {
        await CoupleShellScaffold.refreshCoupleState(context);
      }
      
      // Scroll to top after refresh
      await Future.delayed(const Duration(milliseconds: 100));
      if (mounted && _scrollController.hasClients) {
        _scrollController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi khi lấy mã ghép đôi: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  void _onClickScan(BuildContext context) {
    context.push(AppRoutePaths.coupleScan);
  }

  Future<void> _shareMyCode() async {
    final coupleCode = code.trim();
    if (coupleCode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mã ghép đôi đang được tải. Vui lòng thử lại.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final box =
        _shareButtonKey.currentContext?.findRenderObject() as RenderBox?;
    final qrImageData = await QrPainter(
      data: coupleCode,
      version: QrVersions.auto,
      errorCorrectionLevel: QrErrorCorrectLevel.Q,
    ).toImageData(800);
    if (qrImageData == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không thể tạo ảnh mã QR. Vui lòng thử lại.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    await SharePlus.instance.share(
      ShareParams(
        title: 'Mã ghép đôi LoveSync',
        text:
            'Mình mời bạn ghép đôi trên LoveSync. Nhập mã ghép đôi của mình: $coupleCode',
        files: [
          XFile.fromData(
            qrImageData.buffer.asUint8List(),
            mimeType: 'image/png',
            name: 'ma-ghep-doi-lovesync.png',
          ),
        ],
        fileNameOverrides: const ['ma-ghep-doi-lovesync.png'],
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  Future<void> _showManualCodeDialog() async {
    _manualCodeController.clear();
    final partnerCode = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final colors = sheetContext.loveColors;
        final textTheme = Theme.of(sheetContext).textTheme;
        return Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: colors.border)),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            MediaQuery.of(sheetContext).viewInsets.bottom + 24,
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colors.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Center(
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: colors.primaryRoseSoft,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      Icons.link_rounded,
                      color: colors.primaryRose,
                      size: 26,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Nhập mã ghép đôi',
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Dán hoặc nhập mã mời từ người ấy để kết nối',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _manualCodeController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.none,
                  textInputAction: TextInputAction.done,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Nhập mã của người ấy',
                    prefixIcon: const Icon(Icons.key_rounded),
                    suffixIcon: TextButton(
                      onPressed: () async {
                        final data = await Clipboard.getData(
                          Clipboard.kTextPlain,
                        );
                        final pasted = data?.text?.trim();
                        if (pasted != null && pasted.isNotEmpty) {
                          _manualCodeController.text = pasted;
                          _manualCodeController.selection =
                              TextSelection.fromPosition(
                                TextPosition(offset: pasted.length),
                              );
                        }
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: colors.primaryRoseDeep,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      child: const Text(
                        'Dán',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  onSubmitted: (value) =>
                      Navigator.of(sheetContext).pop(value),
                ),
                const SizedBox(height: 18),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: colors.loveGradient,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: FilledButton(
                    onPressed: () => Navigator.of(
                      sheetContext,
                    ).pop(_manualCodeController.text),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                    ),
                    child: const Text('Tiếp tục'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    final code = partnerCode?.trim();
    if (code == null || code.isEmpty || !mounted) return;

    try {
      final partner = await _getPartnerByCode(code);
      final userInfo = await _getUserInfo();
      if (!mounted) return;
      context.push(
        AppRoutePaths.couplePartnerInfo,
        extra: {
          'partnerCode': code,
          'partnerName': partner.name,
          'partnerAvatarUrl': partner.avatar,
          'userFullName': userInfo.name,
          'userAvatarUrl': userInfo.avatar,
        },
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Mã ghép đôi không hợp lệ hoặc không thể kiểm tra.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _manualCodeController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;

    return RefreshIndicator(
      onRefresh: fetchCoupleCode,
      child: SingleChildScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Bắt đầu hành trình cùng nhau',
              textAlign: TextAlign.center,
              style: textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Đưa mã QR này cho người ấy quét hoặc quét mã của họ để mở không gian riêng của hai bạn.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            if (isLoading && code.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primaryRoseSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'MÃ GHÉP ĐÔI CỦA BẠN',
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.primaryRoseDeep,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SelectableText(
                      code,
                      style: textTheme.headlineMedium?.copyWith(
                        letterSpacing: 2.0,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: colors.border),
                      ),
                      child: QrImageView(
                        data: code,
                        size: 200,
                        eyeStyle: QrEyeStyle(
                          eyeShape: QrEyeShape.circle,
                          color: colors.primaryRoseDeep,
                        ),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.circle,
                          color: Color(0xFF1E161A),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          size: 18,
                          color: colors.successSage,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Kết nối riêng tư & mã hóa đầu cuối',
                          style: textTheme.labelSmall?.copyWith(
                            color: colors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 24),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: colors.loveGradient,
                borderRadius: BorderRadius.circular(999),
              ),
              child: FilledButton.icon(
                onPressed: () => _onClickScan(context),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                ),
                icon: const Icon(Icons.qr_code_scanner_rounded),
                label: const Text('Quét mã của người ấy'),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _showManualCodeDialog,
              icon: const Icon(Icons.keyboard_outlined),
              label: const Text('Nhập mã ghép đôi thủ công'),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              key: _shareButtonKey,
              onPressed: _shareMyCode,
              icon: const Icon(Icons.share_outlined, size: 18),
              label: const Text('Chia sẻ mã của tôi'),
            ),
          ],
        ),
      ),
    );
  }
}
