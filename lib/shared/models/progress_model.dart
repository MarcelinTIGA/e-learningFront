/// Progression d'un apprenant dans une formation (dénormalisé côté backend).
class FormationProgressModel {
  final int id;
  final int formationId;
  final String formationTitre;
  final String? formationImage;
  final int completedLessons;
  final int totalLessons;
  final int passedQuizzes;
  final int totalQuizzes;
  final double percentage;
  final bool isCompleted;
  final int? lastAccessedLessonId;
  final String? lastAccessedAt;

  const FormationProgressModel({
    required this.id,
    required this.formationId,
    required this.formationTitre,
    this.formationImage,
    required this.completedLessons,
    required this.totalLessons,
    required this.passedQuizzes,
    required this.totalQuizzes,
    required this.percentage,
    required this.isCompleted,
    this.lastAccessedLessonId,
    this.lastAccessedAt,
  });

  factory FormationProgressModel.fromJson(Map<String, dynamic> json) {
    return FormationProgressModel(
      id: json['id'] as int,
      formationId: json['formation'] as int? ?? 0,
      formationTitre: json['formation_titre'] as String? ?? '',
      formationImage: json['formation_image'] as String?,
      completedLessons: json['completed_lessons'] as int? ?? 0,
      totalLessons: json['total_lessons'] as int? ?? 0,
      passedQuizzes: json['passed_quizzes'] as int? ?? 0,
      totalQuizzes: json['total_quizzes'] as int? ?? 0,
      percentage: double.tryParse(json['percentage'].toString()) ?? 0.0,
      isCompleted: json['is_completed'] as bool? ?? false,
      lastAccessedLessonId: json['last_accessed_lesson'] as int?,
      lastAccessedAt: json['last_accessed_at'] as String?,
    );
  }
}

/// Progression sur une leçon individuelle.
class LessonProgressModel {
  final int id;
  final int lessonId;
  final bool completed;
  final int videoPositionSeconds;
  final String? lastAccessedAt;

  const LessonProgressModel({
    required this.id,
    required this.lessonId,
    required this.completed,
    required this.videoPositionSeconds,
    this.lastAccessedAt,
  });

  factory LessonProgressModel.fromJson(Map<String, dynamic> json) {
    return LessonProgressModel(
      id: json['id'] as int,
      lessonId: json['lesson'] as int? ?? 0,
      completed: json['completed'] as bool? ?? false,
      videoPositionSeconds: json['video_position_seconds'] as int? ?? 0,
      lastAccessedAt: json['last_accessed_at'] as String?,
    );
  }
}
