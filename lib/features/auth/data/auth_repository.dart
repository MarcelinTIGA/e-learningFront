import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/token_storage.dart';
import '../../../core/constants/api_constants.dart';
import '../../../shared/models/user_model.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.read(apiClientProvider),
    ref.read(tokenStorageProvider),
  );
});

/// Gère toutes les opérations d'authentification : login, register, logout.
class AuthRepository {
  final ApiClient _api;
  final TokenStorage _storage;

  AuthRepository(this._api, this._storage);

  /// Connexion — retourne l'utilisateur connecté et sauvegarde les tokens.
  Future<UserModel> login(String email, String password) async {
    final response = await _api.post(ApiConstants.login, data: {
      'email': email,
      'password': password,
    });

    final data = response.data as Map<String, dynamic>;
    final tokens = data['tokens'] as Map<String, dynamic>;
    await _storage.saveTokens(
      accessToken: tokens['access'] as String,
      refreshToken: tokens['refresh'] as String,
    );

    return UserModel.fromJson(data['user'] as Map<String, dynamic>);
  }

  /// Inscription — crée le compte et connecte directement.
  Future<UserModel> register({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String role, // apprenant ou formateur uniquement
  }) async {
    final response = await _api.post(ApiConstants.register, data: {
      'email': email,
      'password1': password,
      'password2': password,
      'first_name': firstName,
      'last_name': lastName,
      'role': role,
    });

    final data = response.data as Map<String, dynamic>;
    final tokens = data['tokens'] as Map<String, dynamic>;
    await _storage.saveTokens(
      accessToken: tokens['access'] as String,
      refreshToken: tokens['refresh'] as String,
    );

    return UserModel.fromJson(data['user'] as Map<String, dynamic>);
  }

  /// Récupère le profil de l'utilisateur connecté.
  Future<UserModel> getMe() async {
    final response = await _api.get(ApiConstants.me);
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Met à jour les informations du profil (téléphone, bio).
  Future<UserModel> updateProfile({String? phone, String? bio}) async {
    final profileData = <String, dynamic>{};
    if (phone != null) profileData['phone'] = phone;
    if (bio != null) profileData['bio'] = bio;
    final response = await _api.patch(ApiConstants.me, data: {
      'profile': profileData,
    });
    return UserModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Déconnexion — blackliste le refresh token et efface le stockage local.
  Future<void> logout() async {
    try {
      final refreshToken = await _storage.getRefreshToken();
      if (refreshToken != null) {
        await _api.post(ApiConstants.logout, data: {'refresh': refreshToken});
      }
    } catch (_) {
      // Même si le serveur échoue, on efface les tokens locaux
    } finally {
      await _storage.clearTokens();
    }
  }
}
