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
import 'package:lovesync_mobile/features/auth/domain/usecases/post_login.dart';
import 'package:lovesync_mobile/features/auth/domain/usecases/post_register.dart';
import 'package:lovesync_mobile/features/e2ee/data/repositories/e2ee_repository_impl.dart';
import 'package:lovesync_mobile/features/e2ee/domain/usecases/e2ee_manager.dart';
import 'package:lovesync_mobile/features/e2ee/presentation/widgets/e2ee_recovery_code_sheet.dart';
import 'package:lovesync_mobile/features/user/data/datasources/user_remote_datasource.dart';
import 'package:lovesync_mobile/features/user/data/repositories/user_repository_impl.dart';
import 'package:lovesync_mobile/features/user/domain/usecases/post_register_device.dart';
import 'package:lovesync_mobile/providers/auth_provider.dart';
import 'package:provider/provider.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<StatefulWidget> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  bool _isShowPassword = false;
  bool _isShowConfirmPassword = false;

  // checkbox
  bool _isChecked = false;
  bool _isLoading = false;

  late final PostRegister _postRegister;
  late final PostLogin _postLogin;
  late final PostRegisterDevice _postRegisterDevice;
  late final E2eeManager _e2eeManager;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    final dio = context.read<DioClient>().dio;
    final authRepository = AuthRepositoryImpl(AuthRemoteDatasource(dio));
    _postRegister = PostRegister(authRepository);
    _postLogin = PostLogin(authRepository);
    _postRegisterDevice = PostRegisterDevice(
      UserRepositoryImpl(UserRemoteDatasource(dio)),
    );
    _e2eeManager = E2eeManager(repository: E2eeRepositoryImpl.fromDio(dio));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();

    if (name.isEmpty ||
        email.isEmpty ||
        password.isEmpty ||
        confirmPassword.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng điền đầy đủ thông tin')),
      );
      return;
    }

    if (password != confirmPassword) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mật khẩu xác nhận không khớp')),
      );
      return;
    }

    if (!_isChecked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng đồng ý với điều khoản dịch vụ')),
      );
      return;
    }

    try {
      setState(() {
        _isLoading = true;
      });
      await _postRegister(email, password, confirmPassword, name);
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Đăng ký thành công')));
        context.go(AppRoutePaths.coupleHome);
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Email đã tồn tại')));
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Đăng ký thất bại, vui lòng thử lại')),
          );
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đăng ký thất bại, vui lòng thử lại')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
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
    final code = await showE2eeRecoveryCodeSheet(
      context: context,
      mode: E2eeRecoveryCodeMode.create,
    );
    if (code == null) {
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bạn cần tạo mã khôi phục để tiếp tục.')),
      );
      return false;
    }
    try {
      await _e2eeManager.setupNewKeys(userId: response.id, recoveryCode: code);
      return true;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Tạo tài khoản')),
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
                  Text(
                    'Bắt đầu hành trình yêu',
                    textAlign: TextAlign.center,
                    style: textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Tạo không gian riêng tư để kết nối cùng người ấy',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: colors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Họ và tên', style: textTheme.labelLarge),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.person_outline_rounded),
                            hintText: 'Nhập họ và tên của bạn',
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text('Email', style: textTheme.labelLarge),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.email_outlined),
                            hintText: 'Nhập email của bạn',
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text('Mật khẩu', style: textTheme.labelLarge),
                        const SizedBox(height: 8),
                        TextField(
                          obscureText: !_isShowPassword,
                          controller: _passwordController,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              onPressed: () {
                                setState(() {
                                  _isShowPassword = !_isShowPassword;
                                });
                              },
                              icon: Icon(
                                _isShowPassword
                                    ? Icons.visibility_rounded
                                    : Icons.visibility_off_rounded,
                                size: 20,
                              ),
                            ),
                            hintText: 'Nhập mật khẩu của bạn',
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text('Xác nhận mật khẩu', style: textTheme.labelLarge),
                        const SizedBox(height: 8),
                        TextField(
                          obscureText: !_isShowConfirmPassword,
                          controller: _confirmPasswordController,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              onPressed: () {
                                setState(() {
                                  _isShowConfirmPassword =
                                      !_isShowConfirmPassword;
                                });
                              },
                              icon: Icon(
                                _isShowConfirmPassword
                                    ? Icons.visibility_rounded
                                    : Icons.visibility_off_rounded,
                                size: 20,
                              ),
                            ),
                            hintText: 'Nhập lại mật khẩu',
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Checkbox(
                              value: _isChecked,
                              activeColor: colors.primaryRose,
                              onChanged: (value) {
                                setState(() {
                                  _isChecked = value ?? false;
                                });
                              },
                            ),
                            Expanded(
                              child: RichText(
                                text: TextSpan(
                                  style: textTheme.bodyMedium?.copyWith(
                                    fontSize: 13,
                                  ),
                                  children: [
                                    const TextSpan(text: 'Tôi đồng ý với '),
                                    TextSpan(
                                      text: 'Điều khoản dịch vụ',
                                      style: TextStyle(
                                        color: colors.primaryRoseDeep,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const TextSpan(text: ' và '),
                                    TextSpan(
                                      text: 'Chính sách bảo mật',
                                      style: TextStyle(
                                        color: colors.primaryRoseDeep,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: colors.loveGradient,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: FilledButton(
                            onPressed: _isLoading ? null : _handleRegister,
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                            ),
                            child: const Text('Đăng ký'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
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
}
