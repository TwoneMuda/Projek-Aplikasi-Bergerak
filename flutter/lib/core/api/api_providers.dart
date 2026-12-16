import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:laporin/core/api/api_client.dart';
import 'package:laporin/core/api/api_config.dart';
import 'package:laporin/core/storage/key_value_storage.dart';
import 'package:laporin/features/auth/data/auth_session.dart';

final apiHttpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

class UnauthorizedController extends Notifier<int> {
  @override
  int build() => 0;

  void notify() {
    state++;
  }
}

final unauthorizedProvider = NotifierProvider<UnauthorizedController, int>(
  UnauthorizedController.new,
);

final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.watch(storageProvider);
  return ApiClient(
    baseUrl: ApiConfig.baseUrl,
    httpClient: ref.watch(apiHttpClientProvider),
    tokenProvider: () => readAuthToken(storage),
    onUnauthorized: () {
      ref.read(unauthorizedProvider.notifier).notify();
    },
  );
});
