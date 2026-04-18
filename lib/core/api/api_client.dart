import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

import '../constants/api_constants.dart';
import 'token_storage.dart';

/// Fournit une instance unique du ApiClient dans toute l'application.
final apiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(ref);
});

/// Client HTTP centralisé basé sur Dio.
///
/// Responsabilités :
///   - Ajouter automatiquement le token JWT à chaque requête
///   - Rafraîchir le token automatiquement si expiré (401)
///   - Gérer les erreurs réseau de façon uniforme
class ApiClient {
  late final Dio _dio;
  final Ref _ref;

  ApiClient(this._ref) {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    // Intercepteur JWT : ajoute le token et gère le refresh automatique
    _dio.interceptors.add(_AuthInterceptor(_dio, _ref));

    // Logger en développement (affiche les requêtes/réponses dans la console)
    _dio.interceptors.add(PrettyDioLogger(
      requestHeader: true,
      requestBody: true,
      responseBody: true,
      responseHeader: false,
      error: true,
      compact: true,
    ));
  }

  // ── Méthodes HTTP ──────────────────────────────────────────────────────────

  Future<Response> get(String path, {Map<String, dynamic>? params}) =>
      _dio.get(path, queryParameters: params);

  Future<Response> post(String path, {dynamic data}) =>
      _dio.post(path, data: data);

  Future<Response> patch(String path, {dynamic data}) =>
      _dio.patch(path, data: data);

  Future<Response> delete(String path) => _dio.delete(path);

  /// Téléchargement de fichier (ex: certificat PDF)
  Future<Response> download(String path, String savePath) =>
      _dio.download(path, savePath);
}

/// Intercepteur qui gère l'authentification JWT automatiquement.
class _AuthInterceptor extends Interceptor {
  final Dio _dio;
  final Ref _ref;
  bool _isRefreshing = false;

  _AuthInterceptor(this._dio, this._ref);

  /// Avant chaque requête : ajoute le token d'accès dans le header Authorization
  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final storage = _ref.read(tokenStorageProvider);
    final token = await storage.getAccessToken();

    if (token != null) {
      // Format standard JWT : "Bearer <token>"
      options.headers['Authorization'] = 'Bearer $token';
    }

    handler.next(options);
  }

  /// En cas d'erreur 401 (token expiré) : tente de rafraîchir le token
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    // 401 = non autorisé → token expiré ou invalide
    if (err.response?.statusCode == 401) {
      final storage = _ref.read(tokenStorageProvider);
      final refreshToken = await storage.getRefreshToken();

      // Si on a un refresh token et qu'on n'est pas déjà en train de rafraîchir
      if (refreshToken != null && !_isRefreshing) {
        _isRefreshing = true;

        try {
          // Appel direct sans intercepteur pour éviter la boucle infinie
          final response = await _dio.post(
            ApiConstants.tokenRefresh,
            data: {'refresh': refreshToken},
            options: Options(headers: {}), // Pas de token JWT sur cette requête
          );

          final newAccessToken = response.data['access'];
          final newRefreshToken = response.data['refresh']; // Rotation activée

          // Sauvegarder les nouveaux tokens
          await storage.saveTokens(
            accessToken: newAccessToken,
            refreshToken: newRefreshToken ?? refreshToken,
          );

          // Réessayer la requête originale avec le nouveau token
          err.requestOptions.headers['Authorization'] = 'Bearer $newAccessToken';
          final retryResponse = await _dio.fetch(err.requestOptions);
          handler.resolve(retryResponse);
          return;
        } catch (_) {
          // Refresh échoué → déconnecter l'utilisateur
          await storage.clearTokens();
        } finally {
          _isRefreshing = false;
        }
      }
    }

    handler.next(err);
  }
}

/// Extension pour convertir les erreurs Dio en messages lisibles
extension DioExceptionX on DioException {
  String get userMessage {
    switch (type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return 'Connexion trop lente. Vérifiez votre réseau.';
      case DioExceptionType.connectionError:
        return 'Impossible de se connecter au serveur.';
      case DioExceptionType.badResponse:
        final status = response?.statusCode;
        final detail = response?.data?['detail'];
        if (detail != null) return detail.toString();
        switch (status) {
          case 400: return 'Données invalides.';
          case 401: return 'Session expirée. Veuillez vous reconnecter.';
          case 403: return 'Accès refusé.';
          case 404: return 'Ressource introuvable.';
          case 500: return 'Erreur serveur. Réessayez plus tard.';
          default:  return 'Erreur $status.';
        }
      default:
        return 'Une erreur inattendue est survenue.';
    }
  }
}
