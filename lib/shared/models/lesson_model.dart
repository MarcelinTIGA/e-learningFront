/// Modèle leçon.
/// content_type : video | pdf | text
class LessonModel {
  final int id;
  final String titre;
  final String contentType; // video / pdf / text
  final String? videoUrl;
  final String? pdfFile;
  final String? textContent;
  final int order;
  final bool isPreview;
  final int durationMinutes;
  final int moduleId;

  const LessonModel({
    required this.id,
    required this.titre,
    required this.contentType,
    this.videoUrl,
    this.pdfFile,
    this.textContent,
    required this.order,
    required this.isPreview,
    required this.durationMinutes,
    required this.moduleId,
  });

  factory LessonModel.fromJson(Map<String, dynamic> json) {
    return LessonModel(
      id: json['id'] as int,
      titre: json['titre'] as String? ?? '',
      contentType: json['content_type'] as String? ?? 'text',
      videoUrl: json['video_url'] as String?,
      pdfFile: json['pdf_file'] as String?,
      textContent: json['text_content'] as String?,
      order: json['order'] as int? ?? 0,
      isPreview: json['is_preview'] as bool? ?? false,
      durationMinutes: json['duration_minutes'] as int? ?? 0,
      moduleId: json['module'] as int? ?? 0,
    );
  }

  bool get isVideo => contentType == 'video';
  bool get isPdf   => contentType == 'pdf';
  bool get isText  => contentType == 'text';
}
