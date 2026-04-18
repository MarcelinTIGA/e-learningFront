import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/models/formation_model.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/catalogue_provider.dart';

/// Catalogue des formations avec recherche, filtres et infinite scroll.
class CatalogueScreen extends ConsumerStatefulWidget {
  const CatalogueScreen({super.key});

  @override
  ConsumerState<CatalogueScreen> createState() => _CatalogueScreenState();
}

class _CatalogueScreenState extends ConsumerState<CatalogueScreen> {
  final _searchController  = TextEditingController();
  final _scrollController  = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    // Déclenche le chargement de la page suivante quand on approche du bas.
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(catalogueNotifierProvider.notifier).loadMore();
    }
  }

  /// Attend 500 ms après la dernière frappe avant de lancer la recherche.
  void _onSearchChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      ref.read(catalogueNotifierProvider.notifier).search(query);
    });
  }

  @override
  Widget build(BuildContext context) {
    final catalogueAsync = ref.watch(catalogueNotifierProvider);
    final user = ref.watch(authProvider).valueOrNull;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text('Catalogue'),
        actions: [
          if (user != null) ...[
            IconButton(
              icon: const Icon(Icons.dashboard_outlined),
              tooltip: 'Tableau de bord',
              onPressed: () => context.go(AppRoutes.dashboard),
            ),
            IconButton(
              icon: const Icon(Icons.person_outline),
              tooltip: 'Mon profil',
              onPressed: () => context.push(AppRoutes.profile),
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          _SearchBar(
            controller: _searchController,
            onChanged: _onSearchChanged,
            onClear: () {
              _searchController.clear();
              ref.read(catalogueNotifierProvider.notifier).search('');
            },
            selectedNiveau: catalogueAsync.valueOrNull?.niveau,
            onNiveauSelected: (niveau) =>
                ref.read(catalogueNotifierProvider.notifier).filterByNiveau(niveau),
          ),
          // Compteur de résultats
          catalogueAsync.whenOrNull(
            data: (state) => state.formations.isNotEmpty
                ? Container(
                    width: double.infinity,
                    color: AppColors.surface,
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md, vertical: AppSpacing.xs),
                    child: Text(
                      '${state.totalCount} formation${state.totalCount > 1 ? 's' : ''}',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                  )
                : null,
          ) ?? const SizedBox.shrink(),
          // Contenu principal
          Expanded(
            child: catalogueAsync.when(
              loading: () => const _SkeletonList(),
              error: (e, _) => _ErrorView(
                message: e.toString(),
                onRetry: () =>
                    ref.read(catalogueNotifierProvider.notifier).refresh(),
              ),
              data: (state) {
                if (state.formations.isEmpty) {
                  return _EmptyView(
                    hasFilters: state.search.isNotEmpty || state.niveau != null,
                    onClear: () {
                      _searchController.clear();
                      ref.read(catalogueNotifierProvider.notifier).search('');
                      ref.read(catalogueNotifierProvider.notifier).filterByNiveau(null);
                    },
                  );
                }
                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () =>
                      ref.read(catalogueNotifierProvider.notifier).refresh(),
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount:
                        state.formations.length + (state.isLoadingMore ? 1 : 0),
                    itemBuilder: (_, i) {
                      if (i == state.formations.length) {
                        return const Padding(
                          padding: EdgeInsets.all(AppSpacing.lg),
                          child: Center(
                              child: CircularProgressIndicator(
                                  color: AppColors.primary)),
                        );
                      }
                      return _FormationCard(formation: state.formations[i]);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── Widgets internes ─────────────────────────────────────────────────────────

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final String? selectedNiveau;
  final ValueChanged<String?> onNiveauSelected;

  const _SearchBar({
    required this.controller,
    required this.onChanged,
    required this.onClear,
    required this.selectedNiveau,
    required this.onNiveauSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary,
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.md, 0, AppSpacing.md, AppSpacing.md),
      child: Column(
        children: [
          // Champ de recherche
          TextField(
            controller: controller,
            style: const TextStyle(color: Colors.white),
            onChanged: onChanged,
            decoration: InputDecoration(
              hintText: 'Rechercher une formation...',
              hintStyle: const TextStyle(color: Colors.white54),
              prefixIcon: const Icon(Icons.search, color: Colors.white70),
              suffixIcon: controller.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, color: Colors.white70),
                      onPressed: onClear,
                    )
                  : null,
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.15),
              contentPadding:
                  const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              border: OutlineInputBorder(
                borderRadius: AppRadius.button,
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          // Filtres niveau
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _NiveauChip(
                    label: 'Tous',
                    value: null,
                    selected: selectedNiveau == null,
                    onSelected: () => onNiveauSelected(null)),
                _NiveauChip(
                    label: 'Débutant',
                    value: 'debutant',
                    selected: selectedNiveau == 'debutant',
                    onSelected: () => onNiveauSelected('debutant')),
                _NiveauChip(
                    label: 'Intermédiaire',
                    value: 'intermediaire',
                    selected: selectedNiveau == 'intermediaire',
                    onSelected: () => onNiveauSelected('intermediaire')),
                _NiveauChip(
                    label: 'Avancé',
                    value: 'avance',
                    selected: selectedNiveau == 'avance',
                    onSelected: () => onNiveauSelected('avance')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NiveauChip extends StatelessWidget {
  final String label;
  final String? value;
  final bool selected;
  final VoidCallback onSelected;

  const _NiveauChip({
    required this.label,
    required this.value,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.xs),
      child: FilterChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        selected: selected,
        onSelected: (_) => onSelected(),
        selectedColor: AppColors.accent,
        labelStyle: TextStyle(
            color: selected ? Colors.white : Colors.white70, fontSize: 12),
        backgroundColor: Colors.white.withValues(alpha: 0.12),
        checkmarkColor: Colors.white,
        side: BorderSide.none,
      ),
    );
  }
}

class _FormationCard extends StatelessWidget {
  final FormationModel formation;

  const _FormationCard({required this.formation});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.card),
      elevation: 2,
      child: InkWell(
        borderRadius: AppRadius.card,
        onTap: () => context.push('/formations/${formation.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image de couverture
            if (formation.image != null)
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadius.md)),
                child: Image.network(
                  formation.image!,
                  height: 140,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _ImagePlaceholder(),
                ),
              )
            else
              _ImagePlaceholder(),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _LevelBadge(niveau: formation.niveau),
                      const Spacer(),
                      Text(
                        Formatters.price(formation.prix),
                        style: const TextStyle(
                          color: AppColors.accent,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    formation.titre,
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  if (formation.formateurName != null)
                    Text(
                      'Par ${formation.formateurName}',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                  const SizedBox(height: AppSpacing.sm),
                  // Stats
                  Row(
                    children: [
                      _MetaItem(
                          icon: Icons.folder_outlined,
                          label: '${formation.modulesCount} modules'),
                      const SizedBox(width: AppSpacing.md),
                      _MetaItem(
                          icon: Icons.play_circle_outline,
                          label: '${formation.lessonsCount} leçons'),
                      const SizedBox(width: AppSpacing.md),
                      _MetaItem(
                          icon: Icons.schedule_outlined,
                          label: Formatters.duration(
                              formation.totalDurationMinutes)),
                    ],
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

class _ImagePlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius:
          const BorderRadius.vertical(top: Radius.circular(AppRadius.md)),
      child: Container(
        height: 100,
        width: double.infinity,
        color: AppColors.primary.withValues(alpha: 0.08),
        child: const Icon(Icons.school_outlined,
            size: 48, color: AppColors.primaryLight),
      ),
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
          horizontal: AppSpacing.sm, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: AppRadius.button,
      ),
      child: Text(FormationLevel.label(niveau),
          style: TextStyle(
              color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}

class _MetaItem extends StatelessWidget {
  final IconData icon;
  final String label;
  const _MetaItem({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 13, color: AppColors.textSecondary),
        const SizedBox(width: 3),
        Text(label,
            style: const TextStyle(
                fontSize: 11, color: AppColors.textSecondary)),
      ],
    );
  }
}

/// Squelette de chargement — évite le flash d'écran blanc.
class _SkeletonList extends StatelessWidget {
  const _SkeletonList();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: 5,
      itemBuilder: (_, _) => const _SkeletonCard(),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.card),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image skeleton
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.md)),
            child: Container(
                height: 100,
                color: AppColors.divider),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SkeletonBox(width: 80, height: 18),
                const SizedBox(height: AppSpacing.sm),
                _SkeletonBox(width: double.infinity, height: 16),
                const SizedBox(height: AppSpacing.xs),
                _SkeletonBox(width: 200, height: 14),
                const SizedBox(height: AppSpacing.sm),
                _SkeletonBox(width: 150, height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  final double width;
  final double height;
  const _SkeletonBox({required this.width, required this.height});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.divider,
        borderRadius: AppRadius.button,
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off_outlined,
                size: 64, color: AppColors.textSecondary),
            const SizedBox(height: AppSpacing.md),
            const Text('Impossible de charger le catalogue',
                style: TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 16)),
            const SizedBox(height: AppSpacing.xs),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 13)),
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

class _EmptyView extends StatelessWidget {
  final bool hasFilters;
  final VoidCallback onClear;
  const _EmptyView({required this.hasFilters, required this.onClear});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_off_outlined,
                size: 64, color: AppColors.textSecondary),
            const SizedBox(height: AppSpacing.md),
            Text(
              hasFilters
                  ? 'Aucune formation ne correspond à votre recherche.'
                  : 'Aucune formation disponible.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            if (hasFilters) ...[
              const SizedBox(height: AppSpacing.md),
              TextButton(
                onPressed: onClear,
                child: const Text('Effacer les filtres',
                    style: TextStyle(color: AppColors.primary)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
