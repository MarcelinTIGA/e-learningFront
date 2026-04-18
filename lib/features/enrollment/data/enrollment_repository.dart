import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../../../shared/models/enrollment_model.dart';

final enrollmentRepositoryProvider = Provider<EnrollmentRepository>((ref) {
  return EnrollmentRepository(ref.read(apiClientProvider));
});

/// Gère les inscriptions et paiements Mobile Money.
class EnrollmentRepository {
  final ApiClient _api;

  EnrollmentRepository(this._api);

  /// Liste les inscriptions de l'utilisateur connecté.
  Future<List<EnrollmentModel>> getMyEnrollments() async {
    final response = await _api.get(ApiConstants.enrollments);
    final data = response.data as Map<String, dynamic>;
    final results = data['results'] as List<dynamic>? ?? [];
    return results
        .map((e) => EnrollmentModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Crée une inscription.
  /// Pour les formations payantes : fournir [phoneNumber] et [provider].
  /// Pour les formations gratuites : inscription immédiatement active.
  Future<EnrollmentModel> enroll({
    required int formationId,
    String phoneNumber = '',
    String provider = '',
  }) async {
    final response = await _api.post(ApiConstants.enrollments, data: {
      'formation_id': formationId,
      if (phoneNumber.isNotEmpty) 'phone_number': phoneNumber,
      if (provider.isNotEmpty) 'provider': provider,
    });
    return EnrollmentModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Annule une inscription.
  Future<void> cancel(int enrollmentId) async {
    await _api.post(ApiConstants.enrollmentCancel(enrollmentId));
  }
}
