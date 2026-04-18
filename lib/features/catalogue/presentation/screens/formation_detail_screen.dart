import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/models/formation_model.dart';
import '../../../../shared/models/enrollment_model.dart';
import '../../data/catalogue_repository.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../enrollment/data/enrollment_repository.dart';

/// Détail d'une formation.
final formationDetailProvider =
    FutureProvider.autoDispose.family<FormationModel, int>((ref, id) {
  return ref.read(catalogueRepositoryProvider).getFormationDetail(id);
});

/// Inscription active de l'utilisateur pour une formation donnée (null = pas inscrit).
final enrollmentForFormationProvider =
    FutureProvider.autoDispose.family<EnrollmentModel?, int>((ref, formationId) async {
  final user = ref.read(authProvider).valueOrNull;
  if (user == null) return null;

  try {
    final enrollments =
        await ref.read(enrollmentRepositoryProvider).getMyEnrollments();
    return enrollments.firstWhere(
      (e) => e.formationId == formationId && (e.isActive || e.isCompleted),
      orElse: () => throw StateError('not_found'),
    );
  } catch (_) {
    return null;
  }
});

/// Détail d'une formation : image, description, contenu, bouton selon statut d'inscription.
class FormationDetailScreen extends ConsumerWidget {
  final int formationId;

  const FormationDetailScreen({super.key, required this.formationId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final formationAsync = ref.watch(formationDetailProvider(formationId));
    final enrollmentAsync =
        ref.watch(enrollmentForFormationProvider(formationId));
    final user = ref.watch(authProvider).valueOrNull;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: formationAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _ErrorView(
          error: e.toString(),
          onRetry: () => ref.invalidate(formationDetailProvider(formationId)),
        ),
        data: (formation) => CustomScrollView(
          slivers: [
            _CoverSliverAppBar(formation: formation),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Niveau + Prix
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        _LevelBadge(niveau: formation.niveau),
                        if (formation.categoryName != null) ...[
                          const SizedBox(width: AppSpacing.sm),
                          _CategoryBadge(name: formation.categoryName!),
                        ],
                        const Spacer(),
                        Text(
                          Formatters.price(formation.prix),
                          style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppColors.accent),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    // Formateur
                    if (formation.formateurName != null)
                      Row(
                        children: [
                          const Icon(Icons.person_outline,
                              size: 16, color: AppColors.textSecondary),
                          const SizedBox(width: 4),
                          Text('Par ${formation.formateurName}',
                              style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13)),
                        ],
                      ),
                    const SizedBox(height: AppSpacing.md),
                    // Stats
                    _StatsRow(formation: formation),
                    const Divider(height: AppSpacing.xl),
                    // Description
                    const Text('Description',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      formation.description,
                      style: const TextStyle(
                          color: AppColors.textSecondary,
                          height: 1.6,
                          fontSize: 14),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    // Boutons d'action selon statut
                    _ActionButtons(
                      formation: formation,
                      formationId: formationId,
                      user: user,
                      enrollment: enrollmentAsync.valueOrNull,
                      isLoadingEnrollment: enrollmentAsync.isLoading,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Widgets internes ─────────────────────────────────────────────────────────

class _CoverSliverAppBar extends StatelessWidget {
  final FormationModel formation;
  const _CoverSliverAppBar({required this.formation});

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 220,
      pinned: true,
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          formation.titre,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        background: formation.image != null
            ? Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    formation.image!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        _DefaultCoverBackground(),
                  ),
                  // Dégradé pour que le titre reste lisible sur l'image
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black54,
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : _DefaultCoverBackground(),
      ),
    );
  }
}

class _DefaultCoverBackground extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary,
      child: const Icon(Icons.school, size: 80, color: Colors.white24),
    );
  }
}

/// Boutons d'action : différents selon si l'utilisateur est connecté et inscrit.
class _ActionButtons extends StatelessWidget {
  final FormationModel formation;
  final int formationId;
  final dynamic user;          // UserModel?
  final EnrollmentModel? enrollment;
  final bool isLoadingEnrollment;

  const _ActionButtons({
    required this.formation,
    required this.formationId,
    required this.user,
    required this.enrollment,
    required this.isLoadingEnrollment,
  });

  @override
  Widget build(BuildContext context) {
    // Non connecté
    if (user == null) {
      return _PrimaryButton(
        label: 'Connectez-vous pour vous inscrire',
        icon: Icons.login,
        onPressed: () => context.go(AppRoutes.login),
      );
    }

    // Chargement du statut d'inscription
    if (isLoadingEnrollment) {
      return const Center(child: CircularProgressIndicator());
    }

    // Déjà inscrit et actif/complété → accès direct au cours
    if (enrollment != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Badge "Inscrit"
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.08),
              borderRadius: AppRadius.card,
              border: Border.all(
                  color: AppColors.success.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle,
                    color: AppColors.success, size: 20),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  enrollment!.isCompleted
                      ? 'Formation terminée'
                      : 'Vous êtes inscrit à cette formation',
                  style: const TextStyle(
                      color: AppColors.success,
                      fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _PrimaryButton(
            label: enrollment!.isCompleted
                ? 'Revoir la formation'
                : 'Continuer la formation',
            icon: Icons.play_arrow,
            onPressed: () =>
                context.push('/formations/$formationId/modules'),
          ),
        ],
      );
    }

    // Pas encore inscrit
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PrimaryButton(
          label: formation.isFree
              ? "S'inscrire gratuitement"
              : "S'inscrire — ${Formatters.price(formation.prix)}",
          icon: formation.isFree
              ? Icons.card_giftcard
              : Icons.shopping_cart_outlined,
          onPressed: () =>
              context.push('/formations/$formationId/enroll'),
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          onPressed: () =>
              context.push('/formations/$formationId/modules'),
          icon: const Icon(Icons.list_alt_outlined),
          label: const Text('Aperçu du contenu'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: const BorderSide(color: AppColors.primary),
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.button),
          ),
        ),
      ],
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  const _PrimaryButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label, style: const TextStyle(fontSize: 15)),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.button),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  final FormationModel formation;
  const _StatsRow({required this.formation});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.lg,
      runSpacing: AppSpacing.sm,
      children: [
        _StatItem(
            icon: Icons.folder_outlined,
            label: '${formation.modulesCount} modules'),
        _StatItem(
            icon: Icons.play_circle_outline,
            label: '${formation.lessonsCount} leçons'),
        _StatItem(
            icon: Icons.schedule_outlined,
            label: Formatters.duration(formation.totalDurationMinutes)),
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String label;
  const _StatItem({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(label,
            style: const TextStyle(
                fontSize: 13, color: AppColors.textSecondary)),
      ],
    );
  }
}

class _LevelBadge extends StatelessWidget {
  final String niveau;
  const _LevelBadge({required this.niveau});

  @override
  Widget build(BuildContext context) {
    final color = FormationLevel.color(niveau);
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: AppRadius.button,
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(FormationLevel.label(niveau),
          style: TextStyle(
              color: color, fontWeight: FontWeight.w600, fontSize: 12)),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  final String name;
  const _CategoryBadge({required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: AppRadius.button,
      ),
      child: Text(name,
          style: const TextStyle(
              color: AppColors.primary, fontSize: 12)),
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
                size: 64, color: AppColors.error),
            const SizedBox(height: AppSpacing.md),
            Text(error,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary)),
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
