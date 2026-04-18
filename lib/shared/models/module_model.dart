import 'lesson_model.dart';

/// Modèle module — contient une liste de leçons.
class ModuleModel {
  final int id;
  final String titre;
  final String? description;
  final int order;
  final List<LessonModel> lessons;

  const ModuleModel({
    required this.id,
    required this.titre,
    this.description,
    required this.order,
    required this.lessons,
  });

  factory ModuleModel.fromJson(Map<String, dynamic> json) {
    final lessonsJson = json['lessons'] as List<dynamic>? ?? [];
    return ModuleModel(
      id: json['id'] as int,
      titre: json['titre'] as String? ?? '',
      description: json['description'] as String?,
      order: json['order'] as int? ?? 0,
      lessons: lessonsJson
          .map((l) => LessonModel.fromJson(l as Map<String, dynamic>))
          .toList(),
    );
  }
}
