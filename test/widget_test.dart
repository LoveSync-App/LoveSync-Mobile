import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lovesync_mobile/core/network/dio_client.dart';
import 'package:lovesync_mobile/core/storage/auth_storage.dart';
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
import 'package:lovesync_mobile/main.dart';
import 'package:lovesync_mobile/providers/auth_provider.dart';
import 'package:lovesync_mobile/providers/theme_provider.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('MyApp boots safely without Firebase and keeps a single GoRouter', (
    WidgetTester tester,
  ) async {
    final storage = _FakeAuthStorage();
    final authProvider = AuthProvider(storage);
    await authProvider.load();

    final dioClient = DioClient(storage);
    final callRepository = CallRepositoryImpl(
      CallRemoteDatasource(dioClient.dio),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
          Provider<DioClient>.value(value: dioClient),
          ChangeNotifierProvider<CallProvider>(
            create: (_) => CallProvider(
              startCall: StartCall(callRepository),
              acceptCall: AcceptCall(callRepository),
              rejectCall: RejectCall(callRepository),
              cancelCall: CancelCall(callRepository),
              endCall: EndCall(callRepository),
              getActiveCall: GetActiveCall(callRepository),
              issueCallToken: IssueCallToken(callRepository),
            ),
          ),
        ],
        child: const MyApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _FakeAuthStorage implements AuthStorage {
  @override
  Future<void> deleteAccessToken() async {}

  @override
  Future<void> deleteRefreshToken() async {}

  @override
  Future<void> deleteUserId() async {}

  @override
  Future<String?> readAccessToken() async => null;

  @override
  Future<String?> readRefreshToken() async => null;

  @override
  Future<String?> readUserId() async => null;

  @override
  Future<void> saveAccessToken(String value) async {}

  @override
  Future<void> saveRefreshToken(String value) async {}

  @override
  Future<void> saveUserId(String value) async {}
}
