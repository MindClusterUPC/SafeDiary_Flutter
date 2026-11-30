import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:safediary_clinical/shared/domain/models/clinical_models.dart';

abstract interface class SessionStore {
  Future<UserSession?> read();
  Future<void> write(UserSession session);
  Future<void> clear();
}

class SecureSessionStore implements SessionStore {
  SecureSessionStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _storage;
  static const _key = 'safediary_clinical_session_v1';
  Future<void> _pending = Future.value();
  @override
  Future<UserSession?> read() async {
    await _pending;
    final value = await _storage.read(key: _key);
    if (value == null) return null;
    try {
      return UserSession.fromJson(jsonDecode(value) as Json);
    } on FormatException {
      await clear();
      return null;
    } on TypeError {
      await clear();
      return null;
    }
  }

  Future<void> _enqueue(Future<void> Function() action) {
    final operation = _pending.then((_) => action());
    _pending = operation.catchError((Object _) {});
    return operation;
  }

  @override
  Future<void> write(UserSession session) => _enqueue(
    () => _storage.write(key: _key, value: jsonEncode(session.toJson())),
  );
  @override
  Future<void> clear() => _enqueue(() => _storage.delete(key: _key));
}
