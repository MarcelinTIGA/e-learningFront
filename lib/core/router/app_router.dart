import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/profile_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/catalogue/presentation/screens/catalogue_screen.dart';
import '../../features/catalogue/presentation/screens/formation_detail_screen.dart';
import '../../features/enrollment/presentation/screens/enrollment_screen.dart';
import '../../features/formation/presentation/screens/lesson_screen.dart';
import '../../features/formation/presentation/screens/module_list_screen.dart';
import '../../features/quiz/presentation/screens/quiz_screen.dart';
import '../../features/quiz/presentation/screens/quiz_result_screen.dart';
import '../../features/progress/presentation/screens/dashboard_screen.dart';
import '../../features/certificates/presentation/screens/certificates_screen.dart';
import '../../features/dashboard/presentation/screens/formateur_dashboard_screen.dart';
import '../../features/dashboard/presentation/screens/admin_dashboard_screen.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../shared/models/lesson_model.dart';

/// Noms des routes pour navigation typée (évite les typos dans les strings).
class AppRoutes {
  static const splash             = '/';
  static const login              = '/login';
  static const register           = '/register';
  static const forgotPassword     = '/forgot-password';
  static const catalogue          = '/catalogue';
  static const formationDetail    = '/formations/:id';
  static const enrollment         = '/formations/:id/enroll';
  static const moduleList         = '/formations/:id/modules';
  static const lesson             = '/lessons/:id';
  static const moduleQuiz         = '/formations/:formationId/modules/:moduleId/quiz';
  static const moduleQuizResult   = '/formations/:formationId/modules/:moduleId/quiz/result';
  static const dashboard          = '/dashboard';
  static const dashboardFormateur = '/dashboard/formateur';
  static const dashboardAdmin     = '/dashboard/admin';
  static const certificates       = '/certificates';
  static const profile            = '/profile';
}

/// Routes accessibles sans être connecté (y compris le splash pendant le chargement).
const _publicRoutes = {
  AppRoutes.splash,
  AppRoutes.login,
  AppRoutes.register,
  AppRoutes.forgotPassword,
};

/// ChangeNotifier qui écoute [authProvider] et notifie GoRouter à chaque changement.
///
/// Principe : GoRouter appelle [redirect] uniquement lors d'une navigation OU
/// quand [refreshListenable] émet une notification. En connectant ce notifier
/// à [authProvider], le router se réévalue automatiquement après login/logout.
class _AuthStateNotifier extends ChangeNotifier {
  _AuthStateNotifier(this._ref) {
    // Déclenche une réévaluation du router à chaque changement d'état auth.
    _ref.listen<AsyncValue>(authProvider, (_, _) => notifyListeners());
  }

  final Ref _ref;
}

/// Provider du router GoRouter.
/// Dépend de [authProvider] via [refreshListenable] pour les redirections automatiques.
final appRouterProvider = Provider<GoRouter>((ref) {
  final notifier = _AuthStateNotifier(ref);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: true,
    // refreshListenable relie authProvider au router :
    // chaque login/logout déclenche une réévaluation de redirect().
    refreshListenable: notifier,
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final location = state.matchedLocation;

      // Pendant le chargement initial (vérification du token), rester sur le splash.
      if (authState.isLoading) {
        return location == AppRoutes.splash ? null : AppRoutes.splash;
      }

      final isAuthenticated = authState.valueOrNull != null;
      final isPublic = _publicRoutes.contains(location);

      // Non connecté sur le splash → aller au login
      if (!isAuthenticated && location == AppRoutes.splash) return AppRoutes.login;

      // Non connecté et page protégée → login
      if (!isAuthenticated && !isPublic) return AppRoutes.login;

      // Connecté et sur une page d'auth → rediriger vers la bonne page d'accueil
      if (isAuthenticated && isPublic && location != AppRoutes.splash) {
        return _homeRoute(authState.valueOrNull!.role);
      }

      // Splash + connecté → rediriger vers la page d'accueil selon le rôle
      if (isAuthenticated && location == AppRoutes.splash) {
        return _homeRoute(authState.valueOrNull!.role);
      }

      return null; // Pas de redirection
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (_, _) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (_, _) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.catalogue,
        builder: (_, _) => const CatalogueScreen(),
      ),
      GoRoute(
        path: AppRoutes.formationDetail,
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);
          return FormationDetailScreen(formationId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.enrollment,
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);
          return EnrollmentScreen(formationId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.moduleList,
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);
          return ModuleListScreen(formationId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.lesson,
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);
          final lesson = state.extra is LessonModel ? state.extra as LessonModel : null;
          return LessonScreen(lessonId: id, preloadedLesson: lesson);
        },
      ),
      GoRoute(
        path: AppRoutes.moduleQuiz,
        builder: (context, state) {
          final formationId = int.parse(state.pathParameters['formationId']!);
          final moduleId = int.parse(state.pathParameters['moduleId']!);
          return QuizScreen(moduleId: moduleId, formationId: formationId);
        },
      ),
      GoRoute(
        path: AppRoutes.moduleQuizResult,
        builder: (context, state) {
          final formationId = int.parse(state.pathParameters['formationId']!);
          final moduleId = int.parse(state.pathParameters['moduleId']!);
          final extra = state.extra as Map<String, dynamic>?;
          return QuizResultScreen(
              moduleId: moduleId, formationId: formationId, result: extra);
        },
      ),
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (_, _) => const DashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.dashboardFormateur,
        builder: (_, _) => const FormateurDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.dashboardAdmin,
        builder: (_, _) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.certificates,
        builder: (_, _) => const CertificatesScreen(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (_, _) => const ProfileScreen(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text('Page introuvable : ${state.uri}')),
    ),
  );
});

/// Retourne la route d'accueil selon le rôle de l'utilisateur.
String _homeRoute(String role) {
  if (role == 'administrateur') return AppRoutes.dashboardAdmin;
  if (role == 'formateur') return AppRoutes.dashboardFormateur;
  return AppRoutes.catalogue;
}
