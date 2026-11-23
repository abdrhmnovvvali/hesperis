import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_ce/hive.dart';

import 'token_storage_service.dart';

/// AES-256 key for encrypted Hive boxes (journal). Generated once, kept in
/// the Keychain / Keystore, never written to disk in plain text.
class EncryptionKeyService {
  EncryptionKeyService([FlutterSecureStorage? storage])
    : _storage = storage ?? TokenStorageService.defaultStorage;

  final FlutterSecureStorage _storage;
  static const _journalKey = 'hesperis.journal_key';

  Future<HiveAesCipher> journalCipher() async {
    var encoded = await _storage.read(key: _journalKey);
    if (encoded == null) {
      encoded = base64Encode(Hive.generateSecureKey());
      await _storage.write(key: _journalKey, value: encoded);
    }
    return HiveAesCipher(base64Decode(encoded));
  }
}
