import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../features/auth/data/auth_repository.dart';
import '../../../../shared/models/user_model.dart';

/// État d'authentification : null = non chargé, UserModel = connecté.
/// AsyncValue gère les 3 états : loading, data, error.
final authProvider = AsyncNotifierProvider<AuthNotifier, UserModel?>(
  AuthNotifier.new,
);

class AuthNotifier extends AsyncNotifier<UserModel?> {
  @override
  Future<UserModel?> build() async {
    // Au démarrage : vérifie si un token existe et récupère le profil.
    final repo = ref.read(authRepositoryProvider);
    try {
      return await repo.getMe();
    } catch (_) {
      return null; // Pas de token ou token invalide → non connecté
    }
  }

  Future<void> login(String email, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(authRepositoryProvider);
      return repo.login(email, password);
    });
  }

  Future<void> register({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String role,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(authRepositoryProvider);
      return repo.register(
        email: email,
        password: password,
        firstName: firstName,
        lastName: lastName,
        role: role,
      );
    });
  }

  Future<void> updateProfile({String? phone, String? bio}) async {
    final repo = ref.read(authRepositoryProvider);
    final updated = await repo.updateProfile(phone: phone, bio: bio);
    state = AsyncData(updated);
  }

  Future<void> logout() async {
    final repo = ref.read(authRepositoryProvider);
    await repo.logout();
    state = const AsyncData(null);
  }
}
