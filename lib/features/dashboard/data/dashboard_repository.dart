import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/constants/api_constants.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return DashboardRepository(ref.read(apiClientProvider));
});

/// Accès aux statistiques du tableau de bord (apprenant, formateur, admin).
class DashboardRepository {
  final ApiClient _api;

  DashboardRepository(this._api);

  /// Stats de l'apprenant : formations en cours, certificats, quiz réussis.
  Future<Map<String, dynamic>> getStudentDashboard() async {
    final response = await _api.get(ApiConstants.dashboardStudent);
    return response.data as Map<String, dynamic>;
  }

  /// Stats du formateur : ses formations, nombre d'apprenants, revenus.
  Future<Map<String, dynamic>> getFormateurDashboard() async {
    final response = await _api.get(ApiConstants.dashboardFormateur);
    return response.data as Map<String, dynamic>;
  }

  /// Stats globales admin.
  Future<Map<String, dynamic>> getAdminDashboard() async {
    final response = await _api.get(ApiConstants.dashboardAdmin);
    return response.data as Map<String, dynamic>;
  }
}
