import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:laporin/app/app.dart';
import 'package:laporin/core/api/api_providers.dart';
import 'package:laporin/core/api/api_exception.dart';
import 'package:laporin/core/storage/key_value_storage.dart';
import 'package:laporin/features/auth/data/auth_providers.dart';
import 'package:laporin/features/auth/data/auth_session.dart';
import 'package:laporin/features/auth/domain/auth_user.dart';

import '../helpers/auth_test_helpers.dart';

const _user = AuthUser(
  id: 1,
  name: 'Budi Santoso',
  email: 'budi@example.com',
  phone: '081234567801',
);

http.Response _json(Object? body, {int status = 200}) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );
}

http.Response _unauthorized() {
  return _json({
    'success': false,
    'message': 'Silakan login terlebih dahulu',
    'data': null,
  }, status: 401);
}

MockClient _expiredTokenClient() {
  return MockClient((request) async {
    if (request.url.path.endsWith('/login')) {
      return _json({
        'success': true,
        'message': 'Login berhasil',
        'data': {'user': _user.toJson(), 'token': 'new-token'},
      });
    }
    return _unauthorized();
  });
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  Future<ProviderContainer> pumpSignedInApp(
    WidgetTester tester,
    MemoryStorage storage,
  ) async {
    await writeAuthSession(storage, token: 'expired-token', user: _user);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageProvider.overrideWithValue(storage),
          apiHttpClientProvider.overrideWithValue(_expiredTokenClient()),
          ...mockCatalogOverrides(),
          ...mockClaimOverrides(),
        ],
        child: const LaporinApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Laporan terbaru'), findsOneWidget);
    return ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
  }

  testWidgets(
    'respons 401 menghapus sesi, mengarahkan ke halaman masuk, dan menampilkan pesan sesi berakhir',
    (tester) async {
      final storage = MemoryStorage();
      final container = await pumpSignedInApp(tester, storage);

      await tester.runAsync(() async {
        await expectLater(
          container.read(apiClientProvider).get('/claims'),
          throwsA(
            isA<ApiException>().having(
              (error) => error.statusCode,
              'status',
              401,
            ),
          ),
        );
        await Future<void>.delayed(Duration.zero);
      });
      await tester.pumpAndSettle();

      expect(find.text('Masuk ke Laporin'), findsOneWidget);
      expect(find.text('Sesi berakhir, silakan masuk lagi.'), findsOneWidget);
      expect(find.text('Laporan terbaru'), findsNothing);
      expect(await storage.read(authSessionKey), isNull);
      expect(container.read(sessionExpiredProvider), isTrue);
    },
  );

  testWidgets('pesan sesi berakhir hilang setelah berhasil masuk lagi', (
    tester,
  ) async {
    final storage = MemoryStorage();
    final container = await pumpSignedInApp(tester, storage);

    await tester.runAsync(() async {
      await expectLater(
        container.read(apiClientProvider).get('/claims'),
        throwsA(isA<ApiException>()),
      );
      await Future<void>.delayed(Duration.zero);
    });
    await tester.pumpAndSettle();
    expect(find.text('Sesi berakhir, silakan masuk lagi.'), findsOneWidget);

    await tester.ensureVisible(find.widgetWithText(TextButton, 'Isi'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Isi'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Laporan terbaru'), findsOneWidget);
    expect(container.read(sessionExpiredProvider), isFalse);
  });

  testWidgets(
    'keluar saat token sudah kedaluwarsa tidak memunculkan pesan sesi berakhir',
    (tester) async {
      final storage = MemoryStorage();
      final container = await pumpSignedInApp(tester, storage);

      await tester.runAsync(() async {
        await container.read(authControllerProvider.notifier).logout();
      });
      await tester.pumpAndSettle();

      expect(find.text('Masuk ke Laporin'), findsOneWidget);
      expect(find.text('Sesi berakhir, silakan masuk lagi.'), findsNothing);
      expect(container.read(sessionExpiredProvider), isFalse);
      expect(await storage.read(authSessionKey), isNull);
    },
  );
}
