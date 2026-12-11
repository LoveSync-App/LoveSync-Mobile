import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:lovesync_mobile/app_routes.dart';
import 'package:lovesync_mobile/core/network/dio_client.dart';
import 'package:lovesync_mobile/core/theme/lovesync_colors.dart';
import 'package:lovesync_mobile/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:lovesync_mobile/features/auth/data/datasources/google_auth_datasource.dart';
import 'package:lovesync_mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:lovesync_mobile/features/auth/domain/entities/login_response.dart';
import 'package:lovesync_mobile/features/auth/domain/usecases/post_google_login.dart';
import 'package:lovesync_mobile/features/auth/domain/usecases/post_login.dart';
import 'package:lovesync_mobile/features/e2ee/data/repositories/e2ee_repository_impl.dart';
import 'package:lovesync_mobile/features/e2ee/domain/usecases/e2ee_manager.dart';
import 'package:lovesync_mobile/features/e2ee/presentation/widgets/e2ee_recovery_code_sheet.dart';
import 'package:lovesync_mobile/features/user/data/datasources/user_remote_datasource.dart';
import 'package:lovesync_mobile/features/user/data/repositories/user_repository_impl.dart';
import 'package:lovesync_mobile/features/user/domain/usecases/post_register_device.dart';
import 'package:lovesync_mobile/providers/auth_provider.dart';
import 'package:provider/provider.dart';
import 'package:google_sign_in/google_sign_in.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<StatefulWidget> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late final PostLogin _postLogin;
  late final PostGoogleLogin _postGoogleLogin;
  late final PostRegisterDevice _postRegisterDevice;
  late final GoogleAuthDatasource _googleAuthDatasource;
  late final E2eeManager _e2eeManager;

  bool _isShowPassword = false;
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;

  @override
  initState() {
    super.initState();
    final authRepository = AuthRepositoryImpl(
      AuthRemoteDatasource(context.read<DioClient>().dio),
    );
    _postLogin = PostLogin(authRepository);
    _postGoogleLogin = PostGoogleLogin(authRepository);
    _googleAuthDatasource = GoogleAuthDatasource();
    _e2eeManager = E2eeManager(
      repository: E2eeRepositoryImpl.fromDio(context.read<DioClient>().dio),
    );
    _postRegisterDevice = PostRegisterDevice(
      UserRepositoryImpl(UserRemoteDatasource(context.read<DioClient>().dio)),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final notice = context.read<AuthProvider>().consumeAuthNotice();
      if (notice != null && notice.isNotEmpty) {
        _showMessage(notice);
      }
    });
  }

  void _onClickLogin() async {
    try {
      setState(() {
        _isLoading = true;
      });

      final email = _emailController.text.trim();
      final password = _passwordController.text.trim();

      if (email.isEmpty || password.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Vui lòng nhập đầy đủ email và mật khẩu'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      final response = await _postLogin.call(email, password);

      if (mounted) await _completeLogin(response);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            behavior: SnackBarBehavior.floating,
          ),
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

  Future<void> _onClickGoogleLogin() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    try {
      final identity = await _googleAuthDatasource.signIn();
      final response = await _postGoogleLogin(
        firebaseIdToken: identity.firebaseIdToken,
        name: identity.name,
        avatar: identity.avatar,
      );
      if (mounted) await _completeLogin(response);
    } on GoogleSignInException catch (error) {
      if (error.code != GoogleSignInExceptionCode.canceled) {
        await _resetGoogleSession();
        if (mounted) {
          _showMessage(error.description ?? 'Không thể đăng nhập Google.');
        }
      }
    } on FirebaseAuthException catch (error) {
      await _resetGoogleSession();
      if (mounted) {
        _showMessage(error.message ?? 'Firebase không thể xác thực Google.');
      }
    } catch (error) {
      await _resetGoogleSession();
      if (mounted) {
        _showMessage(error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resetGoogleSession() async {
    try {
      await _googleAuthDatasource.signOut();
    } catch (_) {
      // Ignore cleanup failures; the application session was not created.
    }
  }

  Future<void> _completeLogin(LoginResponse response) async {
    final authProvider = context.read<AuthProvider>();
    await authProvider.loginWithTokens(
      accessToken: response.accessToken,
      refreshToken: response.refreshToken,
      userId: response.id,
      notify: false,
    );
    final e2eeReady = await _ensureE2eeReady(response);
    if (!e2eeReady) {
      await authProvider.logout();
      await _resetGoogleSession();
      if (mounted) {
        _showMessage('Bạn cần hoàn tất mã khôi phục để dùng tài khoản này.');
      }
      return;
    }
    await authProvider.loginWithTokens(
      accessToken: response.accessToken,
      refreshToken: response.refreshToken,
      userId: response.id,
    );
    try {
      final fcmToken = await FirebaseMessaging.instance.getToken();
      if (fcmToken?.isNotEmpty == true) {
        await _postRegisterDevice(fcmToken!);
      }
    } catch (_) {
      // Login remains valid even when device-token registration is unavailable.
    }
    if (!mounted) return;
    _showMessage('Đăng nhập thành công!');
    context.go(AppRoutePaths.coupleHome);
  }

  Future<bool> _ensureE2eeReady(LoginResponse response) async {
    if (response.e2eeSetupRequired) {
      _e2eeManager.preGenerateKeyPair();
      final code = await showE2eeRecoveryCodeSheet(
        context: context,
        mode: E2eeRecoveryCodeMode.create,
      );
      if (code == null || !mounted) return false;
      try {
        await runWithE2eeProgressDialog<void>(
          context: context,
          title: 'Đang thiết lập mã hóa đầu cuối',
          subtitle:
              'Đang tạo cặp khóa bảo mật RSA-2048 riêng tư và sao lưu an toàn. Vui lòng đợi giây lát...',
          task: () => _e2eeManager.setupNewKeys(
            userId: response.id,
            recoveryCode: code,
          ),
        );
        return true;
      } catch (error) {
        if (mounted) {
          _showMessage(error.toString().replaceFirst('Exception: ', ''));
        }
        return false;
      }
    }

    if (await _e2eeManager.hasLocalKeys(response.id)) {
      return true;
    }

    if (!mounted) return false;
    final code = await showE2eeRecoveryCodeSheet(
      context: context,
      mode: E2eeRecoveryCodeMode.recover,
    );
    if (code == null || !mounted) return false;
    try {
      await runWithE2eeProgressDialog<void>(
        context: context,
        title: 'Đang mở khóa mã hóa',
        subtitle: 'Đang giải mã khóa riêng tư từ bản sao lưu an toàn...',
        task: () =>
            _e2eeManager.recoverKeys(userId: response.id, recoveryCode: code),
      );
      return true;
    } catch (_) {
      if (mounted) {
        _showMessage('Mã khôi phục không đúng hoặc khóa đã bị hỏng.');
      }
      return false;
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.loveColors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                20,
                28,
                20,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: colors.primaryRose.withValues(alpha: 0.24),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.asset(
                          'assets/logo.png',
                          width: 72,
                          height: 72,
                          cacheWidth: 216,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Chào mừng quay lại',
                    textAlign: TextAlign.center,
                    style: textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Không gian riêng tư chỉ dành riêng cho hai bạn',
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 28),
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
                        const SizedBox(height: 18),
                        Text('Mật khẩu', style: textTheme.labelLarge),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _passwordController,
                          obscureText: !_isShowPassword,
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
                        const SizedBox(height: 4),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () {
                              context.push(AppRoutePaths.authForgotPassword);
                            },
                            child: const Text('Quên mật khẩu?'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: colors.loveGradient,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: FilledButton(
                            onPressed: _isLoading ? null : _onClickLogin,
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                            ),
                            child: const Text('Đăng nhập'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      const Expanded(child: Divider()),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'Hoặc tiếp tục với',
                          style: textTheme.labelSmall,
                        ),
                      ),
                      const Expanded(child: Divider()),
                    ],
                  ),
                  const SizedBox(height: 18),
                  OutlinedButton.icon(
                    onPressed: _isLoading ? null : _onClickGoogleLogin,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: colors.surface,
                      foregroundColor: colors.ink,
                      side: BorderSide(color: colors.border),
                    ),
                    icon: const FaIcon(FontAwesomeIcons.google, size: 18),
                    label: const Text('Tiếp tục bằng Google'),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Chưa có tài khoản?', style: textTheme.bodyMedium),
                      TextButton(
                        onPressed: () {
                          context.push(AppRoutePaths.authRegister);
                        },
                        child: const Text('Đăng ký ngay'),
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
