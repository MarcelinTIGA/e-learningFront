import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:percent_indicator/percent_indicator.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/models/lesson_model.dart';
import '../../../../shared/models/module_model.dart';
import '../../../../shared/models/progress_model.dart';
import '../providers/formation_provider.dart';

/// Liste des modules et leçons d'une formation avec barre de progression.
class ModuleListScreen extends ConsumerWidget {
  final int formationId;

  const ModuleListScreen({super.key, required this.formationId});


  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modulesAsync = ref.watch(modulesProvider(formationId));
    final progressAsync = ref.watch(formationProgressProvider(formationId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Contenu du cours'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(modulesProvider(formationId));
              ref.invalidate(formationProgressProvider(formationId));
            },
          ),
        ],
      ),
      body: modulesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _ErrorView(
          error: e.toString(),
          onRetry: () => ref.invalidate(modulesProvider(formationId)),
        ),
        data: (modules) {
          if (modules.isEmpty) {
            return const Center(
              child: Text('Aucun module disponible.',
                  style: TextStyle(color: AppColors.textSecondary)),
            );
          }

          final progress = progressAsync.valueOrNull;
          final lastLessonId = progress?.lastAccessedLessonId;

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(modulesProvider(formationId));
              ref.invalidate(formationProgressProvider(formationId));
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: modules.length + (progress != null ? 1 : 0),
              itemBuilder: (_, i) {
                if (progress != null && i == 0) {
                  return _ProgressHeader(progress: progress);
                }
                final idx = progress != null ? i - 1 : i;
                return _ModuleExpansion(
                  module: modules[idx],
                  formationId: formationId,
                  lastLessonId: lastLessonId,
                );
              },
            ),
          );
        },
      ),
    );
  }
}

// ── Widgets internes ─────────────────────────────────────────────────────────

class _ProgressHeader extends StatelessWidget {
  final FormationProgressModel progress;

  const _ProgressHeader({required this.progress});

  @override
  Widget build(BuildContext context) {
    final pct = (progress.percentage / 100).clamp(0.0, 1.0);

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.card),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Votre progression',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                Text(
                  Formatters.percent(progress.percentage),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            LinearPercentIndicator(
              lineHeight: 8,
              percent: pct,
              backgroundColor: AppColors.primary.withValues(alpha: 0.1),
              progressColor:
                  progress.isCompleted ? AppColors.success : AppColors.primary,
              barRadius: const Radius.circular(4),
              padding: EdgeInsets.zero,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${progress.completedLessons}/${progress.totalLessons} leçons'
              ' · ${progress.passedQuizzes}/${progress.totalQuizzes} quiz',
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 12),
            ),
            if (progress.isCompleted) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.1),
                  borderRadius: AppRadius.button,
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.emoji_events, size: 14, color: AppColors.success),
                    SizedBox(width: 4),
                    Text('Formation terminée !',
                        style: TextStyle(
                            color: AppColors.success,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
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

class _ModuleExpansion extends StatelessWidget {
  final ModuleModel module;
  final int formationId;
  final int? lastLessonId;

  const _ModuleExpansion({
    required this.module,
    required this.formationId,
    this.lastLessonId,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.card),
      child: ExpansionTile(
        initiallyExpanded: true,
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withValues(alpha: 0.1),
          child: Text(
            '${module.order}',
            style: const TextStyle(
                color: AppColors.primary, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(module.titre,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
          '${module.lessons.length} leçon${module.lessons.length > 1 ? 's' : ''}',
          style: const TextStyle(
              fontSize: 12, color: AppColors.textSecondary),
        ),
        children: [
          ...module.lessons.map((lesson) => _LessonTile(
                lesson: lesson,
                isLastAccessed: lesson.id == lastLessonId,
              )),
          _QuizTile(moduleId: module.id, formationId: formationId),
        ],
      ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  final LessonModel lesson;
  final bool isLastAccessed;

  const _LessonTile({required this.lesson, this.isLastAccessed = false});

  IconData get _contentIcon {
    if (lesson.isVideo) return Icons.play_circle_outline;
    if (lesson.isPdf) return Icons.picture_as_pdf_outlined;
    return Icons.article_outlined;
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      tileColor: isLastAccessed
          ? AppColors.primary.withValues(alpha: 0.05)
          : null,
      contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
      leading: Icon(
        _contentIcon,
        color: lesson.isPreview ? AppColors.success : AppColors.primaryLight,
      ),
      title: Text(
        lesson.titre,
        style: TextStyle(
          fontSize: 14,
          color: isLastAccessed ? AppColors.primary : AppColors.textPrimary,
          fontWeight:
              isLastAccessed ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
      subtitle: Row(
        children: [
          if (Formatters.duration(lesson.durationMinutes) != '--')
            Text(
              Formatters.duration(lesson.durationMinutes),
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary),
            ),
          if (isLastAccessed) ...[
            const SizedBox(width: AppSpacing.xs),
            const Text('• En cours',
                style: TextStyle(fontSize: 11, color: AppColors.primary)),
          ],
        ],
      ),
      trailing: lesson.isPreview
          ? const Chip(
              label: Text('Aperçu',
                  style: TextStyle(fontSize: 11, color: Colors.white)),
              backgroundColor: AppColors.success,
              padding: EdgeInsets.zero,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            )
          : isLastAccessed
              ? const Icon(Icons.play_arrow,
                  size: 16, color: AppColors.primary)
              : null,
      onTap: () => context.push('/lessons/${lesson.id}', extra: lesson),
    );
  }
}

class _QuizTile extends StatelessWidget {
  final int moduleId;
  final int formationId;

  const _QuizTile({required this.moduleId, required this.formationId});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Divider(height: 1, indent: AppSpacing.lg, endIndent: AppSpacing.lg),
        ListTile(
          contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
          leading: const CircleAvatar(
            radius: 16,
            backgroundColor: AppColors.accent,
            child: Icon(Icons.quiz_outlined, size: 16, color: Colors.white),
          ),
          title: const Text(
            'Quiz du module',
            style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: AppColors.accent),
          ),
          subtitle: const Text(
            'Testez vos connaissances',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          trailing: const Icon(Icons.arrow_forward_ios,
              size: 14, color: AppColors.accent),
          onTap: () => context
              .push('/formations/$formationId/modules/$moduleId/quiz'),
        ),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;

  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline,
                size: 48, color: AppColors.error),
            const SizedBox(height: AppSpacing.md),
            Text(error,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: AppSpacing.lg),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
