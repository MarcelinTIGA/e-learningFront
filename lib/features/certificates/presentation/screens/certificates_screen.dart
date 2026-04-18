import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/models/certificate_model.dart';
import '../../data/certificates_repository.dart';

/// Provider de la liste des certificats de l'utilisateur.
final myCertificatesProvider =
    FutureProvider.autoDispose<List<CertificateModel>>((ref) {
  return ref.read(certificatesRepositoryProvider).getMyCertificates();
});

/// Écran des certificats obtenus par l'apprenant.
class CertificatesScreen extends ConsumerWidget {
  const CertificatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final certificatesAsync = ref.watch(myCertificatesProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Mes certificats'),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(myCertificatesProvider.future),
        child: certificatesAsync.when(
          loading: () =>
              const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline,
                      size: 48, color: AppColors.error),
                  const SizedBox(height: AppSpacing.md),
                  Text(e.toString(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: AppColors.textSecondary)),
                  const SizedBox(height: AppSpacing.lg),
                  ElevatedButton.icon(
                    onPressed: () =>
                        ref.invalidate(myCertificatesProvider),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Réessayer'),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white),
                  ),
                ],
              ),
            ),
          ),
          data: (certificates) {
            if (certificates.isEmpty) {
              return const _EmptyState();
            }
            return ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: certificates.length,
              itemBuilder: (_, i) =>
                  _CertificateCard(certificate: certificates[i]),
            );
          },
        ),
      ),
    );
  }
}

// ── Widgets internes ─────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accent.withValues(alpha: 0.1),
              ),
              child: const Icon(Icons.workspace_premium_outlined,
                  size: 64, color: AppColors.accent),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text(
              'Aucun certificat pour le moment',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.sm),
            const Text(
              'Terminez une formation complète\npour obtenir votre certificat.',
              style: TextStyle(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _CertificateCard extends ConsumerStatefulWidget {
  final CertificateModel certificate;

  const _CertificateCard({required this.certificate});

  @override
  ConsumerState<_CertificateCard> createState() =>
      _CertificateCardState();
}

class _CertificateCardState extends ConsumerState<_CertificateCard> {
  bool _downloading = false;
  double _downloadProgress = 0;

  Future<void> _downloadAndOpen() async {
    setState(() {
      _downloading = true;
      _downloadProgress = 0;
    });

    try {
      final dir = await getTemporaryDirectory();
      final savePath =
          '${dir.path}/cert_${widget.certificate.id}.pdf';

      await ref
          .read(certificatesRepositoryProvider)
          .downloadCertificatePdf(widget.certificate.id, savePath);

      if (mounted) setState(() => _downloadProgress = 1);

      final result = await OpenFilex.open(savePath);

      if (mounted && result.type != ResultType.done) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Impossible d\'ouvrir le fichier : ${result.message}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur de téléchargement : $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  void _copyCode() {
    Clipboard.setData(
        ClipboardData(text: widget.certificate.verificationCode));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Code copié dans le presse-papiers'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _verifyCertificate() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: SizedBox(
          height: 60,
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
    );

    try {
      final result = await ref
          .read(certificatesRepositoryProvider)
          .verifyCertificate(widget.certificate.verificationCode);

      if (mounted) {
        Navigator.of(context).pop(); // ferme loader
        _showVerificationResult(result);
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur : $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _showVerificationResult(Map<String, dynamic> result) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppRadius.lg))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: AppRadius.button,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Icon(Icons.verified,
                color: AppColors.success, size: 48),
            const SizedBox(height: AppSpacing.md),
            const Text('Certificat authentique',
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: AppSpacing.sm),
            Text(
              result['formation_titre_snapshot'] as String? ??
                  widget.certificate.formationTitre,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Délivré à ${result['user_name'] as String? ?? ''}\nle ${Formatters.date(widget.certificate.issuedAt)}',
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    foregroundColor: Colors.white,
                    shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.button)),
                child: const Text('Fermer'),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cert = widget.certificate;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: AppRadius.card,
        boxShadow: const [
          BoxShadow(
              color: Color(0x1AD4A017),
              blurRadius: 12,
              offset: Offset(0, 4)),
        ],
      ),
      child: ClipRRect(
        borderRadius: AppRadius.card,
        child: Column(
          children: [
            // ── Bandeau doré supérieur ───────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg, vertical: AppSpacing.md),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFD4A017), Color(0xFFF0C040)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.workspace_premium,
                      color: Colors.white, size: 28),
                  const SizedBox(width: AppSpacing.sm),
                  const Text(
                    'CERTIFICAT DE RÉUSSITE',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.25),
                      borderRadius: AppRadius.button,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.verified,
                            color: Colors.white, size: 12),
                        SizedBox(width: 4),
                        Text('Vérifié',
                            style: TextStyle(
                                color: Colors.white, fontSize: 11)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Corps de la carte ────────────────────────────────────────
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Titre de la formation
                  Text(
                    cert.formationTitre,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined,
                          size: 13, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Text(
                        'Obtenu le ${Formatters.date(cert.issuedAt)}',
                        style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                  const Divider(height: AppSpacing.xl),

                  // Code de vérification
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Code de vérification',
                              style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              cert.verificationCode,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                                color: AppColors.textPrimary,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _copyCode,
                        icon: const Icon(Icons.copy_outlined,
                            size: 18, color: AppColors.textSecondary),
                        tooltip: 'Copier le code',
                        visualDensity: VisualDensity.compact,
                      ),
                      IconButton(
                        onPressed: _verifyCertificate,
                        icon: const Icon(Icons.verified_outlined,
                            size: 18, color: AppColors.success),
                        tooltip: 'Vérifier l\'authenticité',
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ── Bouton téléchargement ────────────────────────────────────
            if (cert.pdfFile != null)
              Container(
                color: AppColors.background,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: _downloading
                    ? Column(
                        children: [
                          LinearProgressIndicator(
                            value: _downloadProgress > 0
                                ? _downloadProgress
                                : null,
                            backgroundColor: AppColors.divider,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.accent),
                            borderRadius: AppRadius.button,
                            minHeight: 6,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          const Text(
                            'Téléchargement en cours…',
                            style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary),
                          ),
                        ],
                      )
                    : SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _downloadAndOpen,
                          icon: const Icon(Icons.download_outlined,
                              size: 18),
                          label: const Text('Télécharger le certificat PDF'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.accent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.sm),
                            shape: const RoundedRectangleBorder(
                                borderRadius: AppRadius.button),
                          ),
                        ),
                      ),
              ),
          ],
        ),
      ),
    );
  }
}
