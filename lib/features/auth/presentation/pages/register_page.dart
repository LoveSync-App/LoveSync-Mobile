import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lovesync_mobile/app_routes.dart';
import 'package:lovesync_mobile/core/network/dio_client.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';
import 'package:lovesync_mobile/fcm_initializer.dart';
import 'package:lovesync_mobile/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:lovesync_mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:lovesync_mobile/features/auth/domain/entities/login_response.dart';
import 'package:lovesync_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:lovesync_mobile/features/auth/domain/usecases/post_login.dart';
import 'package:lovesync_mobile/features/auth/domain/usecases/post_register.dart';
import 'package:lovesync_mobile/features/e2ee/data/repositories/e2ee_repository_impl.dart';
import 'package:lovesync_mobile/features/e2ee/domain/usecases/e2ee_manager.dart';
import 'package:lovesync_mobile/features/e2ee/presentation/widgets/e2ee_recovery_code_sheet.dart';
import 'package:lovesync_mobile/features/user/data/datasources/user_remote_datasource.dart';
import 'package:lovesync_mobile/features/user/data/repositories/user_repository_impl.dart';
import 'package:lovesync_mobile/features/user/domain/usecases/post_register_device.dart';
import 'package:lovesync_mobile/providers/auth_provider.dart';
import 'package:pinput/pinput.dart';
import 'package:provider/provider.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<StatefulWidget> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  bool _isShowPassword = false;
  bool _isShowConfirmPassword = false;
  bool _isChecked = false;
  bool _isLoading = false;
  bool _isOtpStep = false;
  int _resendSeconds = 0;
  Timer? _resendTimer;

  late final AuthRepository _authRepository;
  late final PostRegister _postRegister;
  late final PostLogin _postLogin;
  late final PostRegisterDevice _postRegisterDevice;
  late final E2eeManager _e2eeManager;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final TextEditingController _otpController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final dio = context.read<DioClient>().dio;
    _authRepository = AuthRepositoryImpl(AuthRemoteDatasource(dio));
    _postRegister = PostRegister(_authRepository);
    _postLogin = PostLogin(_authRepository);
    _postRegisterDevice = PostRegisterDevice(
      UserRepositoryImpl(UserRemoteDatasource(dio)),
    );
    _e2eeManager = E2eeManager(repository: E2eeRepositoryImpl.fromDio(dio));
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _startResendCooldown() {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = 60);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        timer.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  bool _validateForm() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();

    if (name.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty) {
      _showSnack('Vui lòng điền đầy đủ thông tin');
      return false;
    }

    if (password.length < 6) {
      _showSnack('Mật khẩu cần ít nhất 6 ký tự');
      return false;
    }

    if (password != confirmPassword) {
      _showSnack('Mật khẩu xác nhận không khớp');
      return false;
    }

    if (!_isChecked) {
      _showSnack('Vui lòng đồng ý với điều khoản dịch vụ');
      return false;
    }

    return true;
  }

  Future<void> _handleSendOtp({bool isResend = false}) async {
    if (!isResend && !_validateForm()) return;

    final name = _nameController.text.trim();
    final email = _emailController.text.trim();

    setState(() => _isLoading = true);
    try {
      await _authRepository.requestRegisterOtp(email: email, name: name);
      if (!mounted) return;
      _startResendCooldown();
      setState(() {
        _isOtpStep = true;
        _otpController.clear();
      });
      _showSnack('Đã gửi mã OTP 6 số tới $email');
    } catch (error) {
      _showSnack(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleConfirmRegister() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();
    final otp = _otpController.text.trim();

    if (otp.length != 6) {
      _showSnack('Vui lòng nhập đủ 6 chữ số OTP');
      return;
    }

    try {
      setState(() => _isLoading = true);
      await _postRegister(email, password, confirmPassword, name, otp: otp);
      final loginResponse = await _postLogin(email, password);
      if (!mounted) return;
      final authProvider = context.read<AuthProvider>();
      await authProvider.loginWithTokens(
        accessToken: loginResponse.accessToken,
        refreshToken: loginResponse.refreshToken,
        userId: loginResponse.id,
        notify: false,
      );
      final e2eeReady = await _setupE2eeForNewAccount(loginResponse);
      if (!e2eeReady) {
        await authProvider.logout();
        return;
      }
      await authProvider.loginWithTokens(
        accessToken: loginResponse.accessToken,
        refreshToken: loginResponse.refreshToken,
        userId: loginResponse.id,
      );
      await _registerDeviceIfPossible(loginResponse.id);
      if (mounted) {
        _showSnack('Đăng ký thành công');
        context.go(AppRoutePaths.coupleHome);
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) {
        _showSnack('Email đã tồn tại');
      } else if (e.response?.statusCode == 401) {
        _showSnack('Mã OTP không đúng hoặc đã hết hạn');
      } else {
        _showSnack('Đăng ký thất bại, vui lòng thử lại');
      }
    } catch (_) {
      _showSnack('Đăng ký thất bại, vui lòng thử lại');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _registerDeviceIfPossible(String userId) async {
    if (Firebase.apps.isEmpty) return;
    try {
      final fcmToken = await FirebaseMessaging.instance.getToken();
      if (fcmToken != null && fcmToken.isNotEmpty) {
        await _postRegisterDevice(fcmToken);
      }
      unawaited(FcmInitializer.init(userId: userId));
    } catch (_) {
      // Registration remains valid even when FCM device registration fails.
    }
  }

  Future<bool> _setupE2eeForNewAccount(LoginResponse response) async {
    _e2eeManager.preGenerateKeyPair();
    final code = await showE2eeRecoveryCodeSheet(
      context: context,
      mode: E2eeRecoveryCodeMode.create,
    );
    if (code == null) {
      if (!mounted) return false;
      _showSnack('Bạn cần tạo mã khôi phục để tiếp tục.');
      return false;
    }
    if (!mounted) return false;
    try {
      await runWithE2eeProgressDialog<void>(
        context: context,
        title: 'Đang thiết lập mã hóa đầu cuối',
        subtitle:
            'Đang tạo cặp khóa bảo mật RSA-2048 riêng tư và sao lưu an toàn. Vui lòng đợi giây lát...',
        task: () =>
            _e2eeManager.setupNewKeys(userId: response.id, recoveryCode: code),
      );
      return true;
    } catch (error) {
      _showSnack(error.toString().replaceFirst('Exception: ', ''));
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: _isOtpStep
            ? IconButton(
                icon: Icon(Icons.arrow_back_rounded, color: colors.ink),
                onPressed: () => setState(() => _isOtpStep = false),
              )
            : null,
      ),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                20,
                4,
                20,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: isDark
                            ? const []
                            : [
                                BoxShadow(
                                  color: colors.primaryRose.withValues(
                                    alpha: 0.22,
                                  ),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.asset(
                          'assets/logo.png',
                          width: 56,
                          height: 56,
                          cacheWidth: 168,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _isOtpStep ? 'Xác thực Email' : 'Tạo tài khoản',
                    textAlign: TextAlign.center,
                    style: textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _isOtpStep
                        ? 'Nhập mã OTP 6 chữ số đã gửi đến\n${_emailController.text.trim()}'
                        : 'Bắt đầu không gian riêng dành cho hai bạn',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: colors.border),
                      boxShadow: isDark
                          ? const []
                          : [
                              BoxShadow(
                                color: colors.primaryRose.withValues(
                                  alpha: 0.06,
                                ),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                    ),
                    child: _isOtpStep
                        ? _buildOtpStepBody(colors, textTheme)
                        : _buildInfoStepBody(colors, textTheme),
                  ),
                  const SizedBox(height: 20),
                  if (!_isOtpStep)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Đã có tài khoản?', style: textTheme.bodyMedium),
                        TextButton(
                          onPressed: () => context.pop(),
                          child: const Text('Đăng nhập ngay'),
                        ),
                      ],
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

  Widget _buildInfoStepBody(LoveSyncColors colors, TextTheme textTheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _nameController,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.person_outline_rounded),
            hintText: 'Họ và tên',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.email_outlined),
            hintText: 'Email',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          obscureText: !_isShowPassword,
          controller: _passwordController,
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
            hintText: 'Mật khẩu',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          obscureText: !_isShowConfirmPassword,
          controller: _confirmPasswordController,
          textInputAction: TextInputAction.done,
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
            hintText: 'Xác nhận mật khẩu',
          ),
        ),
        const SizedBox(height: 16),
        InkWell(
          onTap: () => setState(() => _isChecked = !_isChecked),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color:
                        _isChecked ? colors.primaryRose : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color:
                          _isChecked ? colors.primaryRose : colors.inkMuted,
                      width: 1.6,
                    ),
                  ),
                  child: _isChecked
                      ? const Icon(
                          Icons.check_rounded,
                          size: 14,
                          color: Colors.white,
                        )
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text.rich(
                      TextSpan(
                        style: textTheme.bodyMedium?.copyWith(fontSize: 12.5),
                        children: [
                          const TextSpan(text: 'Đồng ý với '),
                          TextSpan(
                            text: 'Điều khoản',
                            style: TextStyle(
                              color: colors.primaryRoseDeep,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const TextSpan(text: ' & '),
                          TextSpan(
                            text: 'Chính sách bảo mật',
                            style: TextStyle(
                              color: colors.primaryRoseDeep,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 1,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: colors.loveGradient,
            borderRadius: BorderRadius.circular(999),
          ),
          child: FilledButton(
            onPressed: _isLoading ? null : () => _handleSendOtp(),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
            ),
            child: const Text('Tiếp tục & Gửi mã OTP'),
          ),
        ),
      ],
    );
  }

  Widget _buildOtpStepBody(LoveSyncColors colors, TextTheme textTheme) {
    final defaultPinTheme = PinTheme(
      width: 46,
      height: 54,
      textStyle: textTheme.titleLarge?.copyWith(
        color: colors.ink,
        fontWeight: FontWeight.w800,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceWarm,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Pinput(
            controller: _otpController,
            length: 6,
            defaultPinTheme: defaultPinTheme,
            focusedPinTheme: defaultPinTheme.copyWith(
              decoration: defaultPinTheme.decoration?.copyWith(
                border: Border.all(color: colors.primaryRose, width: 1.8),
              ),
            ),
            onCompleted: (_) => _handleConfirmRegister(),
          ),
        ),
        const SizedBox(height: 18),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: colors.loveGradient,
            borderRadius: BorderRadius.circular(999),
          ),
          child: FilledButton(
            onPressed: _isLoading ? null : _handleConfirmRegister,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
            ),
            child: const Text('Xác nhận & Tạo tài khoản'),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: TextButton(
            onPressed: (_isLoading || _resendSeconds > 0)
                ? null
                : () => _handleSendOtp(isResend: true),
            child: Text(
              _resendSeconds > 0
                  ? 'Gửi lại mã OTP sau ${_resendSeconds}s'
                  : 'Gửi lại mã OTP',
              style: TextStyle(
                color: _resendSeconds > 0
                    ? colors.inkMuted
                    : colors.primaryRoseDeep,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        Center(
          child: TextButton(
            onPressed: _isLoading
                ? null
                : () => setState(() => _isOtpStep = false),
            child: Text(
              'Quay lại sửa thông tin',
              style: TextStyle(color: colors.inkMuted),
            ),
          ),
        ),
      ],
    );
  }
}
