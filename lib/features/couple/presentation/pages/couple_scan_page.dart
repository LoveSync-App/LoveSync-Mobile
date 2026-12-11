import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lovesync_mobile/app_routes.dart';
import 'package:lovesync_mobile/core/network/dio_client.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';
import 'package:lovesync_mobile/features/couple/data/datasources/couple_remote_datasource.dart';
import 'package:lovesync_mobile/features/couple/data/repositories/couple_repository_impl.dart';
import 'package:lovesync_mobile/features/couple/domain/usecases/get_partner_by_code.dart';
import 'package:lovesync_mobile/features/user/data/datasources/user_remote_datasource.dart';
import 'package:lovesync_mobile/features/user/data/repositories/user_repository_impl.dart';
import 'package:lovesync_mobile/features/user/domain/usecases/get_user_info.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

class CoupleScanPage extends StatefulWidget {
  const CoupleScanPage({super.key});

  @override
  State<CoupleScanPage> createState() => _CoupleScanPageState();
}

class _CoupleScanPageState extends State<CoupleScanPage>
    with SingleTickerProviderStateMixin {
  static const double _scanBoxSize = 260;

  final MobileScannerController _controller = MobileScannerController(
    facing: CameraFacing.back,
  );

  late final AnimationController _animationController;
  late final Animation<double> _scanAnimation;

  late final GetPartnerByCode _getPartnerByCode;
  late final GetUserInfo _getUserInfo;

  bool _isScanned = false;
  bool _torchEnabled = false;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _scanAnimation = Tween<double>(begin: 18, end: _scanBoxSize - 22).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _getPartnerByCode = GetPartnerByCode(
      CoupleRepositoryImpl(
        CoupleRemoteDatasource(context.read<DioClient>().dio),
      ),
    );

    _getUserInfo = GetUserInfo(
      UserRepositoryImpl(UserRemoteDatasource(context.read<DioClient>().dio)),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isScanned) return;
    final barcode = capture.barcodes.firstOrNull;
    final code = barcode?.rawValue;
    if (code == null || code.isEmpty) return;

    HapticFeedback.mediumImpact();
    setState(() => _isScanned = true);
    debugPrint('QR Code: $code');
    try {
      final partner = await _getPartnerByCode.call(code);
      final userInfo = await _getUserInfo.call();

      if (mounted) {
        await context.push(
          AppRoutePaths.couplePartnerInfo,
          extra: {
            'partnerCode': code,
            'partnerName': partner.name,
            'partnerAvatarUrl': partner.avatar,
            'userFullName': userInfo.name,
            'userAvatarUrl': userInfo.avatar,
          },
        );
      }
    } on DioException catch (e) {
      if (mounted) {
        final message = e.response?.statusCode == 404
            ? 'Mã ghép đôi không hợp lệ'
            : 'Lỗi khi lấy thông tin đối phương';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không thể xử lý mã QR. Vui lòng thử lại.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isScanned = false);
      }
    }
  }

  Future<void> _toggleTorch() async {
    try {
      await _controller.toggleTorch();
      if (mounted) {
        setState(() => _torchEnabled = !_torchEnabled);
      }
    } catch (_) {
      // Ignore if device camera does not support flash/torch.
    }
  }

  void _onClickCamera() {
    HapticFeedback.selectionClick();
    _controller.switchCamera();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: Colors.black,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final centerOffset = Offset(
            constraints.maxWidth / 2,
            constraints.maxHeight * 0.46,
          );
          final scanWindow = Rect.fromCenter(
            center: centerOffset,
            width: _scanBoxSize,
            height: _scanBoxSize,
          );

          return Stack(
            fit: StackFit.expand,
            children: [
              // 1. Live Full-Screen Camera Feed
              MobileScanner(
                controller: _controller,
                scanWindow: scanWindow,
                onDetect: _onDetect,
              ),

              // 2. Dark Vignette Scrim with Rounded Transparent Cutout & Pink Corner Brackets
              IgnorePointer(
                child: CustomPaint(
                  size: Size(constraints.maxWidth, constraints.maxHeight),
                  painter: _QrScannerOverlayPainter(
                    scanRect: scanWindow,
                    borderRadius: 28,
                    bracketColor: const Color(0xFFFF75A6),
                  ),
                ),
              ),

              // 3. Smooth Glowing Rose Laser Line inside the Scan Box
              Positioned.fromRect(
                rect: scanWindow,
                child: IgnorePointer(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: AnimatedBuilder(
                      animation: _scanAnimation,
                      builder: (context, _) {
                        return Stack(
                          children: [
                            Positioned(
                              top: _scanAnimation.value,
                              left: 16,
                              right: 16,
                              child: Container(
                                height: 3,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0x00FF75A6),
                                      Color(0xFFFF75A6),
                                      Color(0xFFFFFFFF),
                                      Color(0xFFFF75A6),
                                      Color(0x00FF75A6),
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: colors.primaryRose.withValues(
                                        alpha: 0.7,
                                      ),
                                      blurRadius: 12,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),

              // 4. Top Floating Controls (Back + Title)
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildGlassCircleButton(
                          icon: Icons.arrow_back_rounded,
                          tooltip: 'Quay lại',
                          onTap: () => context.pop(),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.16),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.qr_code_scanner_rounded,
                                size: 16,
                                color: Color(0xFFFF75A6),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Quét mã ghép đôi',
                                style: textTheme.labelLarge?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 44),
                      ],
                    ),
                  ),
                ),
              ),

              // 5. Bottom Hint & Camera/Flash Action Dock
              SafeArea(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.48),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.14),
                            ),
                          ),
                          child: Text(
                            'Đưa mã QR của người ấy vào khung để kết nối',
                            textAlign: TextAlign.center,
                            style: textTheme.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.92),
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _buildActionChip(
                              icon: _torchEnabled
                                  ? Icons.flash_on_rounded
                                  : Icons.flash_off_rounded,
                              label: _torchEnabled ? 'Tắt đèn' : 'Đèn flash',
                              isActive: _torchEnabled,
                              activeColor: colors.primaryRose,
                              onTap: _toggleTorch,
                            ),
                            const SizedBox(width: 24),
                            _buildActionChip(
                              icon: Icons.cameraswitch_rounded,
                              label: 'Đổi camera',
                              isActive: false,
                              activeColor: colors.primaryRose,
                              onTap: _onClickCamera,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // 6. Loading Overlay when looking up scanned partner
              if (_isScanned)
                Container(
                  color: Colors.black.withValues(alpha: 0.58),
                  alignment: Alignment.center,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 20,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: colors.border),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: colors.primaryRose),
                        const SizedBox(height: 14),
                        Text(
                          'Đang tìm người ấy...',
                          style: textTheme.labelLarge,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildGlassCircleButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withValues(alpha: 0.45),
        shape: CircleBorder(
          side: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, color: Colors.white, size: 22),
          ),
        ),
      ),
    );
  }

  Widget _buildActionChip({
    required IconData icon,
    required String label,
    required bool isActive,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: isActive
              ? activeColor
              : Colors.black.withValues(alpha: 0.48),
          shape: CircleBorder(
            side: BorderSide(
              color: isActive
                  ? Colors.white.withValues(alpha: 0.5)
                  : Colors.white.withValues(alpha: 0.18),
            ),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 54,
              height: 54,
              child: Icon(icon, color: Colors.white, size: 24),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.90),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _QrScannerOverlayPainter extends CustomPainter {
  const _QrScannerOverlayPainter({
    required this.scanRect,
    required this.borderRadius,
    required this.bracketColor,
  });

  final Rect scanRect;
  final double borderRadius;
  final Color bracketColor;

  @override
  void paint(Canvas canvas, Size size) {
    final fullPath = Path()..addRect(Offset.zero & size);
    final cutoutRRect = RRect.fromRectAndRadius(
      scanRect,
      Radius.circular(borderRadius),
    );
    final cutoutPath = Path()..addRRect(cutoutRRect);

    // 1. Dark semi-transparent scrim outside scan cutout
    final scrimPath = Path.combine(
      PathOperation.difference,
      fullPath,
      cutoutPath,
    );
    canvas.drawPath(
      scrimPath,
      Paint()..color = Colors.black.withValues(alpha: 0.58),
    );

    // 2. Subtle white inner border around cutout
    canvas.drawRRect(
      cutoutRRect,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // 3. Four crisp rose-pink rounded corner brackets
    final bracketPaint = Paint()
      ..color = bracketColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round;

    const arm = 26.0;
    final r = borderRadius;
    final l = scanRect.left;
    final t = scanRect.top;
    final ri = scanRect.right;
    final b = scanRect.bottom;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(l, t + r + arm)
        ..lineTo(l, t + r)
        ..arcToPoint(Offset(l + r, t), radius: Radius.circular(r))
        ..lineTo(l + r + arm, t),
      bracketPaint,
    );

    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(ri - r - arm, t)
        ..lineTo(ri - r, t)
        ..arcToPoint(Offset(ri, t + r), radius: Radius.circular(r))
        ..lineTo(ri, t + r + arm),
      bracketPaint,
    );

    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(ri, b - r - arm)
        ..lineTo(ri, b - r)
        ..arcToPoint(Offset(ri - r, b), radius: Radius.circular(r))
        ..lineTo(ri - r - arm, b),
      bracketPaint,
    );

    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(l + r + arm, b)
        ..lineTo(l + r, b)
        ..arcToPoint(Offset(l, b - r), radius: Radius.circular(r))
        ..lineTo(l, b - r - arm),
      bracketPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _QrScannerOverlayPainter oldDelegate) {
    return oldDelegate.scanRect != scanRect ||
        oldDelegate.bracketColor != bracketColor;
  }
}
