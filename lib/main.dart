import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lovesync_mobile/core/network/dio_client.dart';
import 'package:lovesync_mobile/core/notifications/background_fcm_handler.dart';
import 'package:lovesync_mobile/core/notifications/local_notification_service.dart';
import 'package:lovesync_mobile/core/storage/impl/secure_auth_storage.dart';
import 'package:lovesync_mobile/core/theme/app_theme.dart';
import 'package:lovesync_mobile/features/call/data/datasources/call_remote_datasource.dart';
import 'package:lovesync_mobile/features/call/data/repositories/call_repository_impl.dart';
import 'package:lovesync_mobile/features/call/domain/usecases/accept_call.dart';
import 'package:lovesync_mobile/features/call/domain/usecases/cancel_call.dart';
import 'package:lovesync_mobile/features/call/domain/usecases/end_call.dart';
import 'package:lovesync_mobile/features/call/domain/usecases/get_active_call.dart';
import 'package:lovesync_mobile/features/call/domain/usecases/issue_call_token.dart';
import 'package:lovesync_mobile/features/call/domain/usecases/reject_call.dart';
import 'package:lovesync_mobile/features/call/domain/usecases/start_call.dart';
import 'package:lovesync_mobile/features/call/presentation/providers/call_provider.dart';
import 'package:lovesync_mobile/features/call/presentation/widgets/call_overlay.dart';
import 'package:lovesync_mobile/features/location/data/datasources/location_remote_datasource.dart';
import 'package:lovesync_mobile/features/location/data/repositories/location_repository_impl.dart';
import 'package:lovesync_mobile/features/location/domain/usecases/get_live_locations.dart';
import 'package:lovesync_mobile/features/location/domain/usecases/post_send_location_snapshot.dart';
import 'package:lovesync_mobile/features/location/domain/usecases/post_start_live_location.dart';
import 'package:lovesync_mobile/features/location/domain/usecases/post_stop_live_location.dart';
import 'package:lovesync_mobile/features/location/domain/usecases/put_update_live_location.dart';
import 'package:lovesync_mobile/features/location/presentation/providers/location_sharing_provider.dart';
import 'package:lovesync_mobile/fcm_initializer.dart';
import 'package:lovesync_mobile/providers/auth_provider.dart';
import 'package:lovesync_mobile/providers/theme_provider.dart';
import 'app_router.dart';
import 'firebase_options.dart';
import 'package:provider/provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
  } catch (error) {
    debugPrint('Không thể tải file .env, sử dụng cấu hình mặc định: $error');
  }

  final authStorage = SecureAuthStorage();
  final authProvider = AuthProvider(authStorage);
  await authProvider.load();

  final themeProvider = ThemeProvider();
  await themeProvider.load();

  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  } catch (error, stackTrace) {
    // Firebase/FCM must not prevent the app from opening after a cold start.
    debugPrint('Không thể khởi tạo Firebase: $error');
    debugPrintStack(stackTrace: stackTrace);
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => authProvider),
        ChangeNotifierProvider(create: (_) => themeProvider),
        Provider<DioClient>(
          create: (context) => DioClient(
            authStorage,
            onUnauthorized: context.read<AuthProvider>().handleUnauthorized,
            onTokenRefreshed: context.read<AuthProvider>().updateTokenPair,
          ),
        ),
        ChangeNotifierProxyProvider<AuthProvider, CallProvider>(
          create: (context) {
            final repository = CallRepositoryImpl(
              CallRemoteDatasource(context.read<DioClient>().dio),
            );
            return CallProvider(
              startCall: StartCall(repository),
              acceptCall: AcceptCall(repository),
              rejectCall: RejectCall(repository),
              cancelCall: CancelCall(repository),
              endCall: EndCall(repository),
              getActiveCall: GetActiveCall(repository),
              issueCallToken: IssueCallToken(repository),
              onSessionRevoked: context.read<AuthProvider>().invalidateSession,
            );
          },
          update: (_, authProvider, callProvider) {
            callProvider?.updateAuth(
              token: authProvider.accessToken,
              userId: authProvider.userId,
            );
            return callProvider!;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, LocationSharingProvider>(
          create: (context) {
            final repository = LocationRepositoryImpl(
              LocationRemoteDatasource(context.read<DioClient>().dio),
            );
            return LocationSharingProvider(
              getLiveLocations: GetLiveLocations(repository),
              postSendLocationSnapshot: PostSendLocationSnapshot(repository),
              postStartLiveLocation: PostStartLiveLocation(repository),
              postStopLiveLocation: PostStopLiveLocation(repository),
              putUpdateLiveLocation: PutUpdateLiveLocation(repository),
            );
          },
          update: (_, authProvider, locationProvider) {
            unawaited(
              locationProvider?.updateAuth(
                token: authProvider.accessToken,
                userId: authProvider.userId,
              ),
            );
            return locationProvider!;
          },
        ),
      ],
      child: const MyApp(),
    ),
  );

  unawaited(_initializePostAppServices(authProvider));
}

Future<void> _initializePostAppServices(AuthProvider authProvider) async {
  try {
    await initializeDateFormatting('vi_VN');
    await LocalNotificationService.initialize();
    await _requestNotificationPermission();
    await FcmInitializer.init(userId: authProvider.userId);
  } catch (error, stackTrace) {
    debugPrint('Không thể khởi tạo Firebase: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}

Future<void> _requestNotificationPermission() async {
  if (Firebase.apps.isEmpty) return;

  final messaging = FirebaseMessaging.instance;

  await messaging.requestPermission(
    alert: true,
    badge: true,
    sound: true,
    provisional: false,
  );

  await messaging.setForegroundNotificationPresentationOptions(
    alert: true,
    badge: true,
    sound: true,
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = AppRouter(context.read<AuthProvider>()).router;
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = context.select<ThemeProvider, ThemeMode>(
      (provider) => provider.themeMode,
    );

    return MaterialApp.router(
      title: 'LoveSync',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('vi', 'VN'), Locale('en')],
      routerConfig: _router,
      builder: (context, child) =>
          CallOverlay(child: child ?? const SizedBox.shrink()),
    );
  }
}
