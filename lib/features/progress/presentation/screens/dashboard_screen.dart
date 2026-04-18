import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:percent_indicator/percent_indicator.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/models/progress_model.dart';
import '../../data/progress_repository.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../dashboard/data/dashboard_repository.dart';

/// Progression de toutes les formations de l'apprenant.
final myProgressProvider =
    FutureProvider.autoDispose<List<FormationProgressModel>>((ref) {
  return ref.read(progressRepositoryProvider).getMyProgress();
});

/// Stats agrégées du tableau de bord apprenant.
final studentDashboardProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) {
  return ref.read(dashboardRepositoryProvider).getStudentDashboard();
});

/// Tableau de bord de l'apprenant : formations en cours, terminées, stats.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).valueOrNull;
    final progressAsync = ref.watch(myProgressProvider);
    final statsAsync = ref.watch(studentDashboardProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(myProgressProvider);
          ref.invalidate(studentDashboardProvider);
        },
        child: CustomScrollView(
          slivers: [
            // ── AppBar avec bienvenue ───────────────────────────────────────
            SliverAppBar(
              expandedHeight: 130,
              pinned: true,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              automaticallyImplyLeading: false,
              actions: [
                IconButton(
                  icon: const Icon(Icons.workspace_premium_outlined),
                  tooltip: 'Mes certificats',
                  onPressed: () => context.push(AppRoutes.certificates),
                ),
                IconButton(
                  icon: const Icon(Icons.person_outline),
                  tooltip: 'Mon profil',
                  onPressed: () => context.push(AppRoutes.profile),
                ),
                IconButton(
                  icon: const Icon(Icons.logout),
                  tooltip: 'Se déconnecter',
                  onPressed: () async {
                    await ref.read(authProvider.notifier).logout();
                    if (context.mounted) context.go(AppRoutes.login);
                  },
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                titlePadding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.md),
                title: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bonjour, ${user?.firstName ?? 'Apprenant'} !',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const Text(
                      'Continuez votre apprentissage',
                      style: TextStyle(fontSize: 11, color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),

            // ── Cartes de stats ────────────────────────────────────────────
            SliverToBoxAdapter(
              child: statsAsync.when(
                loading: () => const SizedBox(height: 80,
                    child: Center(child: CircularProgressIndicator())),
                error: (_, _) => const SizedBox.shrink(),
                data: (stats) => _StatsRow(stats: stats),
              ),
            ),

            // ── Liste des formations ───────────────────────────────────────
            SliverPadding(
              padding: const EdgeInsets.all(AppSpacing.md),
              sliver: progressAsync.when(
                loading: () => const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => SliverFillRemaining(
                  child: Center(child: Text(e.toString())),
                ),
                data: (progressList) {
                  if (progressList.isEmpty) {
                    return SliverFillRemaining(
                      child: _EmptyState(
                          onBrowse: () => context.go(AppRoutes.catalogue)),
                    );
                  }

                  final enCours =
                      progressList.where((p) => !p.isCompleted).toList();
                  final terminees =
                      progressList.where((p) => p.isCompleted).toList();

                  return SliverList(
                    delegate: SliverChildListDelegate([
                      if (enCours.isNotEmpty) ...[
                        _SectionTitle(title: 'En cours (${enCours.length})'),
                        ...enCours.map((p) =>
                            _ProgressCard(progress: p, ref: ref)),
                      ],
                      if (terminees.isNotEmpty) ...[
                        _SectionTitle(
                            title: 'Terminées (${terminees.length})'),
                        ...terminees.map((p) =>
                            _ProgressCard(progress: p, ref: ref)),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      OutlinedButton.icon(
                        onPressed: () => context.go(AppRoutes.catalogue),
                        icon: const Icon(Icons.add),
                        label: const Text('Découvrir plus de formations'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.md),
                          shape: const RoundedRectangleBorder(
                              borderRadius: AppRadius.button),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                    ]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Widgets internes ─────────────────────────────────────────────────────────

class _StatsRow extends StatelessWidget {
  final Map<String, dynamic> stats;
  const _StatsRow({required this.stats});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary,
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.md, 0, AppSpacing.md, AppSpacing.lg),
      child: Row(
        children: [
          _StatChip(
            icon: Icons.play_circle_outline,
            value: '${stats['formations_en_cours'] ?? 0}',
            label: 'En cours',
          ),
          _StatChip(
            icon: Icons.check_circle_outline,
            value: '${stats['formations_terminees'] ?? 0}',
            label: 'Terminées',
          ),
          _StatChip(
            icon: Icons.quiz_outlined,
            value: '${stats['quiz_passes'] ?? 0}',
            label: 'Quiz réussis',
          ),
          _StatChip(
            icon: Icons.workspace_premium_outlined,
            value: '${stats['certificats_obtenus'] ?? 0}',
            label: 'Certificats',
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _StatChip({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: Colors.white70, size: 20),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18)),
          Text(label,
              style: const TextStyle(color: Colors.white70, fontSize: 10),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Text(title,
          style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary)),
    );
  }
}

class _ProgressCard extends StatefulWidget {
  final FormationProgressModel progress;
  final WidgetRef ref;

  const _ProgressCard({required this.progress, required this.ref});

  @override
  State<_ProgressCard> createState() => _ProgressCardState();
}

class _ProgressCardState extends State<_ProgressCard> {
  bool _resuming = false;

  Future<void> _resume() async {
    setState(() => _resuming = true);
    try {
      final result = await widget.ref
          .read(progressRepositoryProvider)
          .resumeFormation(widget.progress.formationId);
      final lessonId = result['lesson_id'] as int?;
      if (mounted && lessonId != null) {
        context.push('/lessons/$lessonId');
      } else if (mounted) {
        context.push(
            '/formations/${widget.progress.formationId}/modules');
      }
    } catch (_) {
      if (mounted) {
        context.push(
            '/formations/${widget.progress.formationId}/modules');
      }
    } finally {
      if (mounted) setState(() => _resuming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = widget.progress;
    final pct = (progress.percentage / 100).clamp(0.0, 1.0);
    final color =
        progress.isCompleted ? AppColors.success : AppColors.primary;

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.card),
      child: InkWell(
        borderRadius: AppRadius.card,
        onTap: () =>
            context.push('/formations/${progress.formationId}/modules'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image de la formation
            if (progress.formationImage != null)
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadius.md)),
                child: Image.network(
                  progress.formationImage!,
                  height: 120,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Titre + badge terminée
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          progress.formationTitre,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 15),
                        ),
                      ),
                      if (progress.isCompleted)
                        const Icon(Icons.emoji_events,
                            color: AppColors.accent, size: 20),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  // Barre de progression
                  LinearPercentIndicator(
                    lineHeight: 8,
                    percent: pct,
                    backgroundColor: color.withValues(alpha: 0.1),
                    progressColor: color,
                    barRadius: const Radius.circular(4),
                    padding: EdgeInsets.zero,
                    animation: true,
                    animationDuration: 600,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  // Stats + pourcentage
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${progress.completedLessons}/${progress.totalLessons} leçons'
                        ' · ${progress.passedQuizzes}/${progress.totalQuizzes} quiz',
                        style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary),
                      ),
                      Text(
                        Formatters.percent(progress.percentage),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                  // Bouton reprendre ou voir détail
                  const SizedBox(height: AppSpacing.sm),
                  if (progress.isCompleted)
                    OutlinedButton.icon(
                      onPressed: () => context
                          .go('/formations/${progress.formationId}/modules'),
                      icon: const Icon(Icons.list_alt_outlined, size: 16),
                      label: const Text('Voir le cours'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.success,
                        side: const BorderSide(color: AppColors.success),
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs),
                        shape: const RoundedRectangleBorder(
                            borderRadius: AppRadius.button),
                      ),
                    )
                  else
                    ElevatedButton.icon(
                      onPressed: _resuming ? null : _resume,
                      icon: _resuming
                          ? const SizedBox(
                              height: 14,
                              width: 14,
                              child: CircularProgressIndicator(
                                  color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.play_arrow, size: 16),
                      label: const Text('Reprendre'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs),
                        shape: const RoundedRectangleBorder(
                            borderRadius: AppRadius.button),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onBrowse;
  const _EmptyState({required this.onBrowse});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.school_outlined,
            size: 64, color: AppColors.textSecondary),
        const SizedBox(height: AppSpacing.md),
        const Text('Aucune formation en cours.',
            style: TextStyle(color: AppColors.textSecondary)),
        const SizedBox(height: AppSpacing.md),
        ElevatedButton.icon(
          onPressed: onBrowse,
          icon: const Icon(Icons.search),
          label: const Text('Parcourir le catalogue'),
          style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white),
        ),
      ],
    );
  }
}
