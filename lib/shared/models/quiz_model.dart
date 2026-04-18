/// Modèle quiz avec questions et réponses.
class QuizModel {
  final int id;
  final String titre;
  final int passingScore;
  final int moduleId;
  final List<QuestionModel> questions;

  const QuizModel({
    required this.id,
    required this.titre,
    required this.passingScore,
    required this.moduleId,
    required this.questions,
  });

  factory QuizModel.fromJson(Map<String, dynamic> json) {
    final questionsJson = json['questions'] as List<dynamic>? ?? [];
    return QuizModel(
      id: json['id'] as int,
      titre: json['titre'] as String? ?? '',
      passingScore: json['passing_score'] as int? ?? 70,
      moduleId: json['module'] as int? ?? 0,
      questions: questionsJson
          .map((q) => QuestionModel.fromJson(q as Map<String, dynamic>))
          .toList(),
    );
  }
}

class QuestionModel {
  final int id;
  final String text;
  final String questionType; // qcm / vrai_faux
  final int order;
  final int points;
  final List<AnswerModel> answers;

  const QuestionModel({
    required this.id,
    required this.text,
    required this.questionType,
    required this.order,
    required this.points,
    required this.answers,
  });

  factory QuestionModel.fromJson(Map<String, dynamic> json) {
    final answersJson = json['answers'] as List<dynamic>? ?? [];
    return QuestionModel(
      id: json['id'] as int,
      text: json['text'] as String? ?? '',
      questionType: json['question_type'] as String? ?? 'qcm',
      order: json['order'] as int? ?? 0,
      points: json['points'] as int? ?? 1,
      answers: answersJson
          .map((a) => AnswerModel.fromJson(a as Map<String, dynamic>))
          .toList(),
    );
  }
}

class AnswerModel {
  final int id;
  final String text;
  final bool? isCorrect; // null pour les apprenants (caché par le backend)

  const AnswerModel({
    required this.id,
    required this.text,
    this.isCorrect,
  });

  factory AnswerModel.fromJson(Map<String, dynamic> json) {
    return AnswerModel(
      id: json['id'] as int,
      text: json['text'] as String? ?? '',
      isCorrect: json['is_correct'] as bool?,
    );
  }
}

/// Résultat d'une tentative de quiz retourné après soumission.
class QuizAttemptModel {
  final int id;
  final int score;
  final int earnedPoints;
  final int totalPoints;
  final bool passed;
  final String attemptedAt;

  const QuizAttemptModel({
    required this.id,
    required this.score,
    required this.earnedPoints,
    required this.totalPoints,
    required this.passed,
    required this.attemptedAt,
  });

  factory QuizAttemptModel.fromJson(Map<String, dynamic> json) {
    return QuizAttemptModel(
      id: json['id'] as int,
      score: (num.tryParse(json['score'].toString()) ?? 0).toInt(),
      earnedPoints: json['earned_points'] as int? ?? 0,
      totalPoints: json['total_points'] as int? ?? 0,
      passed: json['passed'] as bool? ?? false,
      attemptedAt: json['completed_at'] as String? ?? '',
    );
  }
}
