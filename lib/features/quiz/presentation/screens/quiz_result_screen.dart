import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:percent_indicator/percent_indicator.dart';

import '../../../../core/constants/app_constants.dart';

/// Résultat après soumission d'un quiz.
/// [result] contient : score, passed, earnedPoints, totalPoints, passingScore.
class QuizResultScreen extends StatelessWidget {
  final int moduleId;
  final int formationId;
  final Map<String, dynamic>? result;

  const QuizResultScreen({
    super.key,
    required this.moduleId,
    required this.formationId,
    this.result,
  });

  @override
  Widget build(BuildContext context) {
    final score = result?['score'] as int? ?? 0;
    final passed = result?['passed'] as bool? ?? false;
    final earnedPoints = result?['earnedPoints'] as int? ?? 0;
    final totalPoints = result?['totalPoints'] as int? ?? 0;
    final passingScore = result?['passingScore'] as int? ?? 70;

    final color = passed ? AppColors.success : AppColors.error;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Résultat du quiz'),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: [
            const SizedBox(height: AppSpacing.lg),
            // Indicateur circulaire de score
            CircularPercentIndicator(
              radius: 80,
              lineWidth: 10,
              percent: (score / 100).clamp(0.0, 1.0),
              center: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$score%',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  Text(
                    passed ? 'Réussi' : 'Échoué',
                    style: TextStyle(
                        fontSize: 12,
                        color: color,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              progressColor: color,
              backgroundColor: color.withValues(alpha: 0.1),
              circularStrokeCap: CircularStrokeCap.round,
              animation: true,
              animationDuration: 800,
            ),
            const SizedBox(height: AppSpacing.xl),
            // Message principal
            Text(
              passed ? 'Félicitations !' : 'Essayez encore',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              passed
                  ? 'Vous avez réussi ce quiz avec $score%'
                  : 'Score insuffisant ($score% — requis : $passingScore%)',
              textAlign: TextAlign.center,
              style:
                  const TextStyle(color: AppColors.textSecondary, height: 1.5),
            ),
            const SizedBox(height: AppSpacing.xl),
            // Carte de détail
            Card(
              shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.card),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  children: [
                    _ScoreRow(
                      label: 'Score obtenu',
                      value: '$score%',
                      valueColor: color,
                    ),
                    const Divider(height: AppSpacing.lg),
                    _ScoreRow(
                      label: 'Points obtenus',
                      value: '$earnedPoints / $totalPoints',
                    ),
                    const Divider(height: AppSpacing.lg),
                    _ScoreRow(
                      label: 'Score requis',
                      value: '$passingScore%',
                      valueColor: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            // Bouton principal : retour à la formation
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => context.pop(),
                icon: const Icon(Icons.list_alt_outlined),
                label: const Text('Retour au cours'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.button),
                ),
              ),
            ),
            // Bouton retenter si échec
            if (!passed) ...[
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => context.pushReplacement(
                    '/formations/$formationId/modules/$moduleId/quiz',
                  ),
                  icon: const Icon(Icons.replay),
                  label: const Text('Retenter le quiz'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    padding:
                        const EdgeInsets.symmetric(vertical: AppSpacing.md),
                    shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.button),
                  ),
                ),
              ),
            ],
            // Badge "Certificat disponible" si réussi et formation potentiellement terminée
            if (passed) ...[
              const SizedBox(height: AppSpacing.xl),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.08),
                  borderRadius: AppRadius.card,
                  border: Border.all(
                      color: AppColors.accent.withValues(alpha: 0.3)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.workspace_premium, color: AppColors.accent),
                    SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Continuez votre progression pour obtenir le certificat de la formation.',
                        style: TextStyle(
                            color: AppColors.accent, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ScoreRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _ScoreRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(color: AppColors.textSecondary)),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
