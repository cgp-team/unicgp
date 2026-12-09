import 'package:flutter_test/flutter_test.dart';
import 'package:unicgp/core/session/auth_session.dart';
import 'package:unicgp/core/session/session_storage.dart';
import 'package:unicgp/core/session/session_store.dart';

class MemorySessionStorage implements SessionStorage {
  MemorySessionStorage([this.value]);

  String? value;
  var deleteCount = 0;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String value) async => this.value = value;

  @override
  Future<void> delete() async {
    deleteCount++;
    value = null;
  }
}

void main() {
  test('persists and restores a valid session', () async {
    final storage = MemorySessionStorage();
    final first = SessionStore(storage);
    await first.save(
      AuthSession(
        userId: 42,
        accessToken: 'access',
        refreshToken: 'refresh',
        expiresAt: DateTime.utc(2026, 12, 3),
      ),
    );

    final second = SessionStore(storage);
    await second.restore();

    expect(second.initialized, isTrue);
    expect(second.session?.userId, 42);
    expect(second.session?.accessToken, 'access');
    first.dispose();
    second.dispose();
  });

  test('discards corrupt persisted data instead of restoring it', () async {
    final storage = MemorySessionStorage('{broken');
    final store = SessionStore(storage);

    await store.restore();

    expect(store.initialized, isTrue);
    expect(store.session, isNull);
    expect(storage.deleteCount, 1);
    expect(storage.value, isNull);
    store.dispose();
  });
}
