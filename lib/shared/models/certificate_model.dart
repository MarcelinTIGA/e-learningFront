/// Modèle certificat généré quand une formation est complétée à 100%.
class CertificateModel {
  final String id;               // UUID
  final int formationId;
  final String formationTitre;   // snapshot au moment de l'émission
  final String verificationCode; // ex: CERT-2024-ABCD1234
  final String? pdfFile;
  final String issuedAt;

  const CertificateModel({
    required this.id,
    required this.formationId,
    required this.formationTitre,
    required this.verificationCode,
    this.pdfFile,
    required this.issuedAt,
  });

  factory CertificateModel.fromJson(Map<String, dynamic> json) {
    return CertificateModel(
      id: json['id'] as String,
      formationId: json['formation'] as int? ?? 0,
      formationTitre: json['formation_titre'] as String? ?? '',
      verificationCode: json['verification_code'] as String? ?? '',
      pdfFile: json['pdf_file'] as String?,
      issuedAt: json['issued_at'] as String? ?? '',
    );
  }
}
