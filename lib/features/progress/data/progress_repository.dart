import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../../../shared/models/progress_model.dart';

final progressRepositoryProvider = Provider<ProgressRepository>((ref) {
  return ProgressRepository(ref.read(apiClientProvider));
});

/// Accès à la progression des leçons et formations.
class ProgressRepository {
  final ApiClient _api;

  ProgressRepository(this._api);

  /// Progression dans toutes les formations de l'apprenant.
  Future<List<FormationProgressModel>> getMyProgress() async {
    final response = await _api.get(ApiConstants.progressFormations);
    final data = response.data as Map<String, dynamic>;
    final results = data['results'] as List<dynamic>? ?? [];
    return results
        .map((p) => FormationProgressModel.fromJson(p as Map<String, dynamic>))
        .toList();
  }

  /// Progression dans une formation spécifique.
  Future<FormationProgressModel> getFormationProgress(int formationId) async {
    final response =
        await _api.get(ApiConstants.formationProgress(formationId));
    return FormationProgressModel.fromJson(
        response.data as Map<String, dynamic>);
  }

  /// Reprendre là où on s'est arrêté (retourne l'id de la dernière leçon).
  Future<Map<String, dynamic>> resumeFormation(int formationId) async {
    final response =
        await _api.get(ApiConstants.formationResume(formationId));
    return response.data as Map<String, dynamic>;
  }

  /// Marque une leçon comme terminée.
  Future<void> markLessonComplete(int lessonId) async {
    await _api.post(ApiConstants.lessonComplete(lessonId));
  }

  /// Sauvegarde la position de lecture d'une vidéo (en secondes).
  Future<void> saveVideoPosition(int lessonId, int positionSeconds) async {
    await _api.patch(ApiConstants.lessonVideoPosition(lessonId), data: {
      'video_position_seconds': positionSeconds,
    });
  }
}
