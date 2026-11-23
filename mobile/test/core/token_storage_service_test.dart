import 'package:hesperis/core/services/token_storage_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  TokenStorageService service() =>
      TokenStorageService(const FlutterSecureStorage());

  test('save → load restores both tokens', () async {
    FlutterSecureStorage.setMockInitialValues({});
    await service().save(access: 'a1', refresh: 'r1');

    final restored = service();
    await restored.load();

    expect(restored.accessToken, 'a1');
    expect(restored.refreshToken, 'r1');
    expect(restored.hasTokens, isTrue);
  });

  test('clear removes tokens from memory and storage', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final tokens = service();
    await tokens.save(access: 'a1', refresh: 'r1');

    await tokens.clear();
    final restored = service();
    await restored.load();

    expect(tokens.accessToken, isNull);
    expect(restored.hasTokens, isFalse);
  });

  test('a half-saved pair is discarded on load', () async {
    FlutterSecureStorage.setMockInitialValues({
      'hesperis.access_token': 'orphan',
    });

    final tokens = service();
    await tokens.load();

    expect(tokens.accessToken, isNull);
    expect(tokens.refreshToken, isNull);
  });
}
