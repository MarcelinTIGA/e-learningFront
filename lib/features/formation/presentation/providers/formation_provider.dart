import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/models/lesson_model.dart';
import '../../../../shared/models/module_model.dart';
import '../../../../shared/models/progress_model.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../progress/data/progress_repository.dart';
import '../../data/formation_repository.dart';

/// Modules (avec leçons imbriquées) d'une formation.
final modulesProvider =
    FutureProvider.autoDispose.family<List<ModuleModel>, int>((ref, formationId) {
  return ref.read(formationRepositoryProvider).getModules(formationId);
});

/// Progression de l'apprenant pour une formation (null si non connecté ou non inscrit).
final formationProgressProvider =
    FutureProvider.autoDispose.family<FormationProgressModel?, int>((ref, formationId) async {
  final user = ref.read(authProvider).valueOrNull;
  if (user == null) return null;
  try {
    return await ref.read(progressRepositoryProvider).getFormationProgress(formationId);
  } catch (_) {
    return null;
  }
});

/// Détail complet d'une leçon (vidéo / PDF / texte).
final lessonProvider =
    FutureProvider.autoDispose.family<LessonModel, int>((ref, lessonId) {
  return ref.read(formationRepositoryProvider).getLessonDetail(lessonId);
});
