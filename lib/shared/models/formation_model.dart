/// Modèle formation — utilisé dans le catalogue et le détail.
class FormationModel {
  final int id;
  final String titre;
  final String description;
  final String? image;
  final num prix;
  final String niveau;     // debutant / intermediaire / avance
  final String? categoryName;
  final String? formateurName;
  final bool isPublished;
  final int modulesCount;
  final int lessonsCount;
  final int totalDurationMinutes;

  const FormationModel({
    required this.id,
    required this.titre,
    required this.description,
    this.image,
    required this.prix,
    required this.niveau,
    this.categoryName,
    this.formateurName,
    required this.isPublished,
    required this.modulesCount,
    required this.lessonsCount,
    required this.totalDurationMinutes,
  });

  factory FormationModel.fromJson(Map<String, dynamic> json) {
    return FormationModel(
      id: json['id'] as int,
      titre: json['titre'] as String? ?? '',
      description: json['description'] as String? ?? '',
      image: json['image'] as String?,
      prix: num.tryParse(json['prix'].toString()) ?? 0,
      niveau: json['niveau'] as String? ?? 'debutant',
      categoryName: json['category_name'] as String?,
      formateurName: json['formateur_name'] as String?,
      isPublished: json['is_published'] as bool? ?? false,
      modulesCount: json['modules_count'] as int? ?? 0,
      lessonsCount: json['lessons_count'] as int? ?? 0,
      totalDurationMinutes: json['total_duration_minutes'] as int? ?? 0,
    );
  }

  bool get isFree => prix == 0;
}
