import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/app_constants.dart';

/// Fournit une instance unique de TokenStorage.
final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());

/// Gère le stockage sécurisé des tokens JWT.
///
/// Utilise flutter_secure_storage qui chiffre les données :
///   - Android : EncryptedSharedPreferences (AES-256)
///   - iOS     : Keychain
///
/// Les tokens ne sont JAMAIS stockés en clair (pas de SharedPreferences pour ça).
class TokenStorage {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  /// Sauvegarde les deux tokens après login ou refresh.
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await Future.wait([
      _storage.write(key: StorageKeys.accessToken,  value: accessToken),
      _storage.write(key: StorageKeys.refreshToken, value: refreshToken),
    ]);
  }

  Future<String?> getAccessToken()  => _storage.read(key: StorageKeys.accessToken);
  Future<String?> getRefreshToken() => _storage.read(key: StorageKeys.refreshToken);

  /// Supprime tous les tokens (déconnexion).
  Future<void> clearTokens() async {
    await Future.wait([
      _storage.delete(key: StorageKeys.accessToken),
      _storage.delete(key: StorageKeys.refreshToken),
    ]);
  }

  /// Vérifie si un token d'accès existe (utilisateur potentiellement connecté).
  Future<bool> hasTokens() async {
    final token = await getAccessToken();
    return token != null && token.isNotEmpty;
  }
}
