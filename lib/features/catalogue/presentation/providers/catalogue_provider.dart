import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/models/formation_model.dart';
import '../../data/catalogue_repository.dart';

/// État du catalogue : liste + paramètres de filtre + pagination.
class CatalogueState {
  final List<FormationModel> formations;
  final String search;
  final String? niveau;
  final int? categoryId;
  final int page;
  final bool hasMore;
  final int totalCount;
  final bool isLoadingMore;

  const CatalogueState({
    this.formations = const [],
    this.search = '',
    this.niveau,
    this.categoryId,
    this.page = 1,
    this.hasMore = false,
    this.totalCount = 0,
    this.isLoadingMore = false,
  });

  CatalogueState copyWith({
    List<FormationModel>? formations,
    String? search,
    Object? niveau = _sentinel,
    Object? categoryId = _sentinel,
    int? page,
    bool? hasMore,
    int? totalCount,
    bool? isLoadingMore,
  }) {
    return CatalogueState(
      formations: formations ?? this.formations,
      search: search ?? this.search,
      niveau: niveau == _sentinel ? this.niveau : niveau as String?,
      categoryId:
          categoryId == _sentinel ? this.categoryId : categoryId as int?,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      totalCount: totalCount ?? this.totalCount,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

// Sentinel pour distinguer "non passé" de null dans copyWith
const _sentinel = Object();

/// Notifier du catalogue : gère recherche, filtres et pagination.
///
/// On utilise un AsyncNotifier plutôt que FutureProvider.family<..., Map>
/// car les Maps ne supportent pas l'égalité structurelle → provider recréé
/// à chaque build avec l'ancienne approche.
final catalogueNotifierProvider =
    AsyncNotifierProvider<CatalogueNotifier, CatalogueState>(
  CatalogueNotifier.new,
);

class CatalogueNotifier extends AsyncNotifier<CatalogueState> {
  @override
  Future<CatalogueState> build() => _fetch(const CatalogueState());

  /// Lance une nouvelle recherche (réinitialise la pagination).
  Future<void> search(String query) async {
    final current = state.valueOrNull ?? const CatalogueState();
    state = AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetch(current.copyWith(search: query, page: 1, formations: [])),
    );
  }

  /// Filtre par niveau (null = tous).
  Future<void> filterByNiveau(String? niveau) async {
    final current = state.valueOrNull ?? const CatalogueState();
    state = AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetch(current.copyWith(niveau: niveau, page: 1, formations: [])),
    );
  }

  /// Filtre par catégorie (null = toutes).
  Future<void> filterByCategory(int? categoryId) async {
    final current = state.valueOrNull ?? const CatalogueState();
    state = AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetch(
          current.copyWith(categoryId: categoryId, page: 1, formations: [])),
    );
  }

  /// Rafraîchit depuis la page 1 en gardant les filtres actifs.
  Future<void> refresh() async {
    final current = state.valueOrNull ?? const CatalogueState();
    state = AsyncLoading();
    state = await AsyncValue.guard(
      () => _fetch(current.copyWith(page: 1, formations: [])),
    );
  }

  /// Charge la page suivante (infinite scroll).
  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || !current.hasMore || current.isLoadingMore) return;

    // Met à jour l'état avec isLoadingMore=true sans remplacer la liste
    state = AsyncData(current.copyWith(isLoadingMore: true));

    try {
      final nextPage = await _fetch(
          current.copyWith(page: current.page + 1));
      state = AsyncData(nextPage.copyWith(
        formations: [...current.formations, ...nextPage.formations],
      ));
    } catch (_) {
      // Remet l'état précédent sans isLoadingMore si le chargement échoue
      state = AsyncData(current.copyWith(isLoadingMore: false));
    }
  }

  Future<CatalogueState> _fetch(CatalogueState params) async {
    final repo = ref.read(catalogueRepositoryProvider);
    final page = await repo.getCatalogue(
      search: params.search.isEmpty ? null : params.search,
      niveau: params.niveau,
      categoryId: params.categoryId,
      page: params.page,
    );

    return params.copyWith(
      formations: params.page == 1
          ? page.formations
          : [...params.formations, ...page.formations],
      hasMore: page.hasNext,
      totalCount: page.totalCount,
      isLoadingMore: false,
    );
  }
}
