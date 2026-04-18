import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../../../shared/models/module_model.dart';
import '../../../shared/models/lesson_model.dart';

final formationRepositoryProvider = Provider<FormationRepository>((ref) {
  return FormationRepository(ref.read(apiClientProvider));
});

/// Accès aux modules et leçons d'une formation.
class FormationRepository {
  final ApiClient _api;

  FormationRepository(this._api);

  /// Modules (avec leurs leçons) pour une formation donnée.
  /// Utilise le détail formation (public) car /courses/{id}/modules/ est réservé aux formateurs.
  Future<List<ModuleModel>> getModules(int formationId) async {
    final response = await _api.get(ApiConstants.formationDetail(formationId));
    final data = response.data as Map<String, dynamic>;
    final modulesJson = data['modules'] as List<dynamic>? ?? [];
    return modulesJson
        .map((m) => ModuleModel.fromJson(m as Map<String, dynamic>))
        .toList();
  }

  /// Détail d'une leçon (contenu complet : vidéo, PDF ou texte).
  Future<LessonModel> getLessonDetail(int lessonId) async {
    final response = await _api.get(ApiConstants.lessonDetail(lessonId));
    return LessonModel.fromJson(response.data as Map<String, dynamic>);
  }
}
