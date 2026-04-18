import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../../../shared/models/formation_model.dart';

final catalogueRepositoryProvider = Provider<CatalogueRepository>((ref) {
  return CatalogueRepository(ref.read(apiClientProvider));
});

/// Résultat paginé du catalogue.
class CataloguePage {
  final List<FormationModel> formations;
  final int totalCount;
  final bool hasNext;

  const CataloguePage({
    required this.formations,
    required this.totalCount,
    required this.hasNext,
  });
}

/// Accès au catalogue public des formations.
class CatalogueRepository {
  final ApiClient _api;

  CatalogueRepository(this._api);

  Future<CataloguePage> getCatalogue({
    String? search,
    String? niveau,
    int? categoryId,
    num? prixMax,
    int page = 1,
  }) async {
    final params = <String, dynamic>{'page': page};
    if (search != null && search.isNotEmpty) params['search'] = search;
    if (niveau != null) params['niveau'] = niveau;
    if (categoryId != null) params['category'] = categoryId;
    if (prixMax != null) params['prix_max'] = prixMax;

    final response = await _api.get(ApiConstants.catalogue, params: params);
    final data = response.data as Map<String, dynamic>;
    final results = (data['results'] as List<dynamic>? ?? [])
        .map((f) => FormationModel.fromJson(f as Map<String, dynamic>))
        .toList();

    return CataloguePage(
      formations: results,
      totalCount: data['count'] as int? ?? results.length,
      hasNext: data['next'] != null,
    );
  }

  Future<FormationModel> getFormationDetail(int id) async {
    final response = await _api.get(ApiConstants.formationDetail(id));
    return FormationModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<Map<String, dynamic>>> getCategories() async {
    final response = await _api.get(ApiConstants.categories);
    final data = response.data as Map<String, dynamic>;
    return (data['results'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
  }
}
