import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../shared/models/quiz_model.dart';
import '../../data/quiz_repository.dart';
import '../providers/quiz_provider.dart';

/// Écran de passage du quiz d'un module.
class QuizScreen extends ConsumerStatefulWidget {
  final int moduleId;
  final int formationId;

  const QuizScreen({
    super.key,
    required this.moduleId,
    required this.formationId,
  });

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  // question_id → answer_id
  final Map<int, int> _selectedAnswers = {};
  bool _isSubmitting = false;

  Future<void> _submit(QuizModel quiz) async {
    final unanswered =
        quiz.questions.where((q) => !_selectedAnswers.containsKey(q.id)).length;

    if (unanswered > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$unanswered question(s) sans réponse.'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final result = await ref
          .read(quizRepositoryProvider)
          .submitQuiz(quiz.id, _selectedAnswers);

      if (mounted) {
        context.pushReplacement(
          '/formations/${widget.formationId}/modules/${widget.moduleId}/quiz/result',
          extra: {
            'score': result.score,
            'passed': result.passed,
            'earnedPoints': result.earnedPoints,
            'totalPoints': result.totalPoints,
            'passingScore': quiz.passingScore,
          },
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la soumission : $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final quizAsync = ref.watch(quizByModuleProvider(widget.moduleId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: quizAsync.maybeWhen(
          data: (q) => Text(q.titre, overflow: TextOverflow.ellipsis),
          orElse: () => const Text('Quiz'),
        ),
      ),
      body: quizAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _ErrorView(
          error: e.toString(),
          onRetry: () => ref.invalidate(quizByModuleProvider(widget.moduleId)),
          onBack: () => context.pop(),
        ),
        data: (quiz) {
          if (quiz.questions.isEmpty) {
            return _EmptyQuiz(
              onBack: () => context.go(
                  '/formations/${widget.formationId}/modules'),
            );
          }
          return _QuizBody(
            quiz: quiz,
            selectedAnswers: _selectedAnswers,
            isSubmitting: _isSubmitting,
            onAnswerSelected: (questionId, answerId) {
              setState(() => _selectedAnswers[questionId] = answerId);
            },
            onSubmit: () => _submit(quiz),
          );
        },
      ),
    );
  }
}

// ── Widgets internes ─────────────────────────────────────────────────────────

class _QuizBody extends StatelessWidget {
  final QuizModel quiz;
  final Map<int, int> selectedAnswers;
  final bool isSubmitting;
  final void Function(int questionId, int answerId) onAnswerSelected;
  final VoidCallback onSubmit;

  const _QuizBody({
    required this.quiz,
    required this.selectedAnswers,
    required this.isSubmitting,
    required this.onAnswerSelected,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final answered = selectedAnswers.length;
    final total = quiz.questions.length;
    final progress = total == 0 ? 0.0 : answered / total;

    return Column(
      children: [
        // Barre de progression + compteur
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md, vertical: AppSpacing.sm),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Score requis : ${quiz.passingScore}%',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary),
                  ),
                  Text(
                    '$answered / $total répondue${answered > 1 ? 's' : ''}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: answered == total
                          ? AppColors.success
                          : AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              LinearProgressIndicator(
                value: progress,
                backgroundColor: AppColors.divider,
                valueColor: AlwaysStoppedAnimation<Color>(
                  answered == total ? AppColors.success : AppColors.primary,
                ),
                minHeight: 6,
                borderRadius: AppRadius.button,
              ),
            ],
          ),
        ),
        // Liste des questions
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: quiz.questions.length,
            itemBuilder: (_, i) {
              final question = quiz.questions[i];
              return _QuestionCard(
                question: question,
                questionNumber: i + 1,
                selectedAnswerId: selectedAnswers[question.id],
                onAnswerSelected: (answerId) =>
                    onAnswerSelected(question.id, answerId),
              );
            },
          ),
        ),
        // Bouton soumettre
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                  color: Colors.black12,
                  blurRadius: 8,
                  offset: Offset(0, -2))
            ],
          ),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isSubmitting ? null : onSubmit,
              style: ElevatedButton.styleFrom(
                backgroundColor: answered == total
                    ? AppColors.primary
                    : AppColors.primary.withValues(alpha: 0.6),
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(vertical: AppSpacing.md),
                shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.button),
              ),
              child: isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : Text(
                      'Soumettre ($answered/$total)',
                      style: const TextStyle(fontSize: 16),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _QuestionCard extends StatelessWidget {
  final QuestionModel question;
  final int questionNumber;
  final int? selectedAnswerId;
  final ValueChanged<int> onAnswerSelected;

  const _QuestionCard({
    required this.question,
    required this.questionNumber,
    required this.selectedAnswerId,
    required this.onAnswerSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isAnswered = selectedAnswerId != null;

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.card,
        side: BorderSide(
          color: isAnswered
              ? AppColors.success.withValues(alpha: 0.4)
              : AppColors.divider,
          width: isAnswered ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête : numéro + texte + points
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: isAnswered
                      ? AppColors.success
                      : AppColors.primary.withValues(alpha: 0.1),
                  child: isAnswered
                      ? const Icon(Icons.check, size: 14, color: Colors.white)
                      : Text(
                          '$questionNumber',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    question.text,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.1),
                    borderRadius: AppRadius.button,
                  ),
                  child: Text(
                    '${question.points} pt${question.points > 1 ? 's' : ''}',
                    style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.accent,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            // Réponses
            RadioGroup<int>(
              groupValue: selectedAnswerId ?? -1,
              onChanged: (v) => onAnswerSelected(v!),
              child: Column(
                children: question.answers
                    .map((answer) => RadioListTile<int>(
                          value: answer.id,
                          title: Text(answer.text,
                              style: const TextStyle(fontSize: 14)),
                          activeColor: AppColors.primary,
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                        ))
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyQuiz extends StatelessWidget {
  final VoidCallback onBack;
  const _EmptyQuiz({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.quiz_outlined,
                size: 64, color: AppColors.textSecondary),
            const SizedBox(height: AppSpacing.md),
            const Text('Aucune question dans ce quiz.',
                style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: AppSpacing.lg),
            ElevatedButton(
              onPressed: onBack,
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white),
              child: const Text('Retour au cours'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  const _ErrorView({
    required this.error,
    required this.onRetry,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final isNotFound = error.contains('404') || error.contains('not found');

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isNotFound ? Icons.quiz_outlined : Icons.error_outline,
              size: 64,
              color: isNotFound
                  ? AppColors.textSecondary
                  : AppColors.error,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              isNotFound
                  ? 'Ce module n\'a pas de quiz.'
                  : error,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (!isNotFound)
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer'),
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white),
              ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              onPressed: onBack,
              child: const Text('Retour au cours'),
            ),
          ],
        ),
      ),
    );
  }
}
