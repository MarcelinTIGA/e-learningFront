import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/models/quiz_model.dart';
import '../../data/quiz_repository.dart';

/// Quiz chargé pour la prise (questions sans is_correct).
final quizByModuleProvider =
    FutureProvider.autoDispose.family<QuizModel, int>((ref, moduleId) {
  return ref.read(quizRepositoryProvider).getQuizByModule(moduleId);
});
