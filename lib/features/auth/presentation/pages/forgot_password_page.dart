import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lovesync_mobile/core/network/dio_client.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';
import 'package:lovesync_mobile/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:lovesync_mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:lovesync_mobile/features/auth/domain/usecases/post_request_password_reset_otp.dart';
import 'package:lovesync_mobile/features/auth/domain/usecases/post_reset_password_with_otp.dart';
import 'package:pinput/pinput.dart';
import 'package:provider/provider.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<StatefulWidget> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  late final PostRequestPasswordResetOtp _requestPasswordResetOtp;
  late final PostResetPasswordWithOtp _resetPasswordWithOtp;
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  int _currentStep = 0; // 0: Email, 1: OTP, 2: Reset Password
  bool _isShowPassword = false;
  bool _isShowConfirmPassword = false;
  bool _isLoading = false;
  int? _otpExpiresInSeconds;

  @override
  void initState() {
    super.initState();
    final authRepository = AuthRepositoryImpl(
      AuthRemoteDatasource(context.read<DioClient>().dio),
    );
    _requestPasswordResetOtp = PostRequestPasswordResetOtp(authRepository);
    _resetPasswordWithOtp = PostResetPasswordWithOtp(authRepository);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      _showMessage('Vui lòng nhập email.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final expiresInSeconds = await _requestPasswordResetOtp(email);
      if (!mounted) return;
      setState(() {
        _otpExpiresInSeconds = expiresInSeconds;
        _currentStep = 1;
      });
      _showMessage('Nếu email tồn tại, mã OTP đã được gửi.');
    } catch (error) {
      if (mounted) {
        _showMessage(error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _goToResetPassword() {
    final otp = _otpController.text.trim();
    if (otp.length != 6) {
      _showMessage('Vui lòng nhập mã OTP gồm 6 chữ số.');
      return;
    }
    setState(() => _currentStep = 2);
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    final otp = _otpController.text.trim();
    final password = _passwordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();

    if (password.length < 6) {
      _showMessage('Mật khẩu cần có ít nhất 6 ký tự.');
      return;
    }
    if (password != confirmPassword) {
      _showMessage('Mật khẩu xác nhận không khớp.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      await _resetPasswordWithOtp(
        email: email,
        otp: otp,
        password: password,
        passwordConfirm: confirmPassword,
      );
      if (!mounted) return;
      _showMessage('Đặt lại mật khẩu thành công. Vui lòng đăng nhập lại.');
      context.pop();
    } catch (error) {
      if (mounted) {
        _showMessage(error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _handleBack() {
    if (_isLoading) return;
    if (_currentStep > 0) {
      setState(() => _currentStep -= 1);
    } else {
      context.pop();
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  IconData get _stepIcon => switch (_currentStep) {
    1 => Icons.mark_email_read_outlined,
    2 => Icons.key_rounded,
    _ => Icons.lock_reset_rounded,
  };

  String get _stepTitle => switch (_currentStep) {
    1 => 'Xác nhận mã OTP',
    2 => 'Đặt mật khẩu mới',
    _ => 'Quên mật khẩu',
  };

  String get _stepSubtitle => switch (_currentStep) {
    1 => 'Nhập mã 6 chữ số đã được gửi tới email của bạn',
    2 => 'Tạo mật khẩu mới an toàn cho tài khoản của bạn',
    _ => 'Đừng lo, chúng mình sẽ giúp bạn lấy lại mật khẩu nhanh chóng',
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: _handleBack,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        gradient: colors.loveGradient,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: colors.primaryRose.withValues(alpha: 0.24),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Icon(_stepIcon, size: 32, color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    _stepTitle,
                    textAlign: TextAlign.center,
                    style: textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      _stepSubtitle,
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _buildStepDots(colors),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: colors.border),
                      boxShadow: [
                        BoxShadow(
                          color: colors.primaryRose.withValues(alpha: 0.06),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: switch (_currentStep) {
                        1 => _buildOtpInput(colors, textTheme),
                        2 => _buildResetPassword(colors),
                        _ => _buildEmailInput(colors),
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: TextButton.icon(
                      onPressed: _handleBack,
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: Text(
                        _currentStep == 0
                            ? 'Quay lại đăng nhập'
                            : 'Quay lại bước trước',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_isLoading)
              Container(
                width: double.infinity,
                height: double.infinity,
                color: colors.background.withValues(alpha: 0.78),
                child: const Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepDots(LoveSyncColors colors) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (index) {
        final isActive = index == _currentStep;
        final isCompleted = index < _currentStep;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: isActive || isCompleted
                ? colors.primaryRose
                : colors.primaryRoseSoft,
            borderRadius: BorderRadius.circular(999),
          ),
        );
      }),
    );
  }

  Widget _buildGradientButton({
    required LoveSyncColors colors,
    required String label,
    required VoidCallback? onPressed,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: colors.loveGradient,
        borderRadius: BorderRadius.circular(999),
      ),
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
        ),
        child: Text(label),
      ),
    );
  }

  Widget _buildEmailInput(LoveSyncColors colors) {
    return Column(
      key: const ValueKey('step-email'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) {
            if (!_isLoading) _sendOtp();
          },
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.email_outlined),
            hintText: 'Nhập email của bạn',
          ),
        ),
        const SizedBox(height: 18),
        _buildGradientButton(
          colors: colors,
          label: _isLoading ? 'Đang gửi...' : 'Gửi mã khôi phục',
          onPressed: _isLoading ? null : _sendOtp,
        ),
      ],
    );
  }

  Widget _buildOtpInput(LoveSyncColors colors, TextTheme textTheme) {
    final defaultPinTheme = PinTheme(
      width: 48,
      height: 54,
      textStyle: textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        color: colors.ink,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceWarm,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
    );

    final focusedPinTheme = defaultPinTheme.copyWith(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.primaryRose, width: 1.8),
      ),
    );

    return Column(
      key: const ValueKey('step-otp'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Pinput(
            controller: _otpController,
            length: 6,
            defaultPinTheme: defaultPinTheme,
            focusedPinTheme: focusedPinTheme,
          ),
        ),
        if (_otpExpiresInSeconds != null) ...[
          const SizedBox(height: 12),
          Text(
            'Mã có hiệu lực trong ${_otpExpiresInSeconds! ~/ 60} phút.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(fontSize: 13),
          ),
        ],
        const SizedBox(height: 18),
        _buildGradientButton(
          colors: colors,
          label: 'Xác nhận mã OTP',
          onPressed: _isLoading ? null : _goToResetPassword,
        ),
      ],
    );
  }

  Widget _buildResetPassword(LoveSyncColors colors) {
    return Column(
      key: const ValueKey('step-reset'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _passwordController,
          obscureText: !_isShowPassword,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            suffixIcon: IconButton(
              onPressed: () {
                setState(() => _isShowPassword = !_isShowPassword);
              },
              icon: Icon(
                _isShowPassword
                    ? Icons.visibility_rounded
                    : Icons.visibility_off_rounded,
                size: 20,
              ),
            ),
            hintText: 'Mật khẩu mới',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _confirmPasswordController,
          obscureText: !_isShowConfirmPassword,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) {
            if (!_isLoading) _resetPassword();
          },
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            suffixIcon: IconButton(
              onPressed: () {
                setState(
                  () => _isShowConfirmPassword = !_isShowConfirmPassword,
                );
              },
              icon: Icon(
                _isShowConfirmPassword
                    ? Icons.visibility_rounded
                    : Icons.visibility_off_rounded,
                size: 20,
              ),
            ),
            hintText: 'Xác nhận mật khẩu mới',
          ),
        ),
        const SizedBox(height: 18),
        _buildGradientButton(
          colors: colors,
          label: _isLoading ? 'Đang đặt lại...' : 'Đặt lại mật khẩu',
          onPressed: _isLoading ? null : _resetPassword,
        ),
      ],
    );
  }
}
