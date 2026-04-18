import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../../../shared/models/certificate_model.dart';

final certificatesRepositoryProvider =
    Provider<CertificatesRepository>((ref) {
  return CertificatesRepository(ref.read(apiClientProvider));
});

/// Accès aux certificats de l'apprenant.
class CertificatesRepository {
  final ApiClient _api;

  CertificatesRepository(this._api);

  /// Liste tous les certificats de l'utilisateur connecté.
  Future<List<CertificateModel>> getMyCertificates() async {
    final response = await _api.get(ApiConstants.certificates);
    final data = response.data as Map<String, dynamic>;
    final results = data['results'] as List<dynamic>? ?? [];
    return results
        .map((c) => CertificateModel.fromJson(c as Map<String, dynamic>))
        .toList();
  }

  /// Télécharge le PDF du certificat dans [savePath].
  Future<void> downloadCertificatePdf(
    String certId,
    String savePath,
  ) async {
    await _api.download(ApiConstants.certificateDownload(certId), savePath);
  }

  /// Vérifie l'authenticité d'un certificat via son code de vérification.
  Future<Map<String, dynamic>> verifyCertificate(String code) async {
    final response = await _api.get(ApiConstants.certificateVerify(code));
    return response.data as Map<String, dynamic>;
  }
}
