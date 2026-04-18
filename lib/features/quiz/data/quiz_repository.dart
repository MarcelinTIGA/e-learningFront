import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../../../shared/models/quiz_model.dart';

final quizRepositoryProvider = Provider<QuizRepository>((ref) {
  return QuizRepository(ref.read(apiClientProvider));
});

/// Accès aux quiz et soumission des réponses.
class QuizRepository {
  final ApiClient _api;

  QuizRepository(this._api);

  /// Récupère le quiz d'un module (questions sans les bonnes réponses).
  Future<QuizModel> getQuiz(int quizId) async {
    final response = await _api.get(ApiConstants.quizAttempt(quizId));
    return QuizModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Récupère le quiz associé à un module donné.
  Future<QuizModel> getQuizByModule(int moduleId) async {
    final response = await _api.get(ApiConstants.moduleQuiz(moduleId));
    return QuizModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Soumet les réponses et retourne le résultat (score, passed).
  /// [answers] : Map de question_id vers answer_id
  Future<QuizAttemptModel> submitQuiz(
    int quizId,
    Map<int, int> answers,
  ) async {
    final answersPayload = answers.entries
        .map((e) => {'question_id': e.key, 'answer_id': e.value})
        .toList();

    final response = await _api.post(
      ApiConstants.quizSubmit(quizId),
      data: {'answers': answersPayload},
    );
    return QuizAttemptModel.fromJson(response.data as Map<String, dynamic>);
  }

  /// Historique des tentatives pour un quiz.
  Future<List<QuizAttemptModel>> getHistory(int quizId) async {
    final response = await _api.get(ApiConstants.quizHistory(quizId));
    final data = response.data as Map<String, dynamic>;
    final results = data['results'] as List<dynamic>? ?? [];
    return results
        .map((a) => QuizAttemptModel.fromJson(a as Map<String, dynamic>))
        .toList();
  }
}
