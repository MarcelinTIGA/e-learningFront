import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/dashboard_repository.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

/// Stats du formateur via /api/dashboard/formateur/.
final formateurDashboardProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) {
  return ref.read(dashboardRepositoryProvider).getFormateurDashboard();
});

/// Tableau de bord du formateur : stats globales + détail par formation.
class FormateurDashboardScreen extends ConsumerWidget {
  const FormateurDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(formateurDashboardProvider);
    final user = ref.watch(authProvider).valueOrNull;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Espace Formateur'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'Mon profil',
            onPressed: () => context.go(AppRoutes.profile),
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
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(formateurDashboardProvider.future),
        child: dashboardAsync.when(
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
                        ref.invalidate(formateurDashboardProvider),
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
          data: (stats) => ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              // Bienvenue
              Text(
                'Bonjour, ${user?.firstName ?? 'Formateur'} !',
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xs),
              const Text(
                'Voici un aperçu de vos activités',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.xl),

              // Grille de stats
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: AppSpacing.md,
                crossAxisSpacing: AppSpacing.md,
                childAspectRatio: 1.4,
                children: [
                  _StatCard(
                    icon: Icons.school_outlined,
                    label: 'Formations',
                    value: '${stats['total_formations'] ?? 0}',
                    color: AppColors.primary,
                  ),
                  _StatCard(
                    icon: Icons.people_outlined,
                    label: 'Apprenants',
                    value: '${stats['total_apprenants'] ?? 0}',
                    color: AppColors.success,
                  ),
                  _StatCard(
                    icon: Icons.attach_money,
                    label: 'Revenus',
                    value: Formatters.price(
                        stats['total_revenus'] as num? ?? 0),
                    color: AppColors.accent,
                  ),
                  _StatCard(
                    icon: Icons.trending_up_outlined,
                    label: 'Taux complétion',
                    value: Formatters.percent(
                        stats['taux_completion'] as num? ?? 0),
                    color: AppColors.warning,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),

              // Formations récentes
              if (stats['formations'] != null &&
                  (stats['formations'] as List).isNotEmpty) ...[
                const Text('Mes formations',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: AppSpacing.sm),
                ...(stats['formations'] as List<dynamic>).map(
                  (f) => _FormationStatCard(
                      formation: f as Map<String, dynamic>),
                ),
              ] else ...[
                Card(
                  shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.card),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      children: [
                        const Icon(Icons.school_outlined,
                            size: 48, color: AppColors.textSecondary),
                        const SizedBox(height: AppSpacing.md),
                        const Text('Aucune formation publiée.',
                            style: TextStyle(
                                color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      shape:
          const RoundedRectangleBorder(borderRadius: AppRadius.card),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.xs),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: AppRadius.button,
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: color)),
                Text(label,
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FormationStatCard extends StatelessWidget {
  final Map<String, dynamic> formation;

  const _FormationStatCard({required this.formation});

  @override
  Widget build(BuildContext context) {
    final formationId = formation['id'] as int?;

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.card),
      child: InkWell(
        borderRadius: AppRadius.card,
        onTap: formationId != null
            ? () => context.push('/formations/$formationId/modules')
            : null,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      formation['titre'] as String? ?? '',
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                  ),
                  Text(
                    Formatters.price(
                        formation['revenus'] as num? ?? 0),
                    style: const TextStyle(
                        color: AppColors.accent,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  const Icon(Icons.people_outline,
                      size: 14, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Text(
                    '${formation['nb_apprenants'] ?? 0} apprenants',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  const Icon(Icons.trending_up,
                      size: 14, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Text(
                    '${Formatters.percent(formation['taux_completion'] as num? ?? 0)} complétion',
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
