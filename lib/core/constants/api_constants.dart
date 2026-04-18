/// Constantes de l'API backend Django.
///
/// BASE_URL pointe vers le serveur Django en développement.
/// Changer l'adresse IP si le téléphone physique ne peut pas atteindre localhost.
/// Sur émulateur Android : 10.0.2.2 = localhost de la machine hôte.
/// Sur émulateur iOS     : localhost fonctionne directement.
class ApiConstants {
  ApiConstants._(); // Classe non instanciable (que des constantes)

  /// URL de base du backend Django.
  /// 10.0.2.2  = localhost depuis l'émulateur Android
  /// 192.168.0.113 = IP locale pour un téléphone physique sur le même Wi-Fi
  /// Modifier pour la prod : https://api.efglearning.com
  static const String baseUrl = 'http://192.168.0.113:8000/api';

  // ── Auth ──────────────────────────────────────────────────────────────────
  static const String register     = '/auth/register/';
  static const String login        = '/auth/login/';
  static const String logout       = '/auth/logout/';
  static const String tokenRefresh = '/auth/token/refresh/';
  static const String changePassword = '/auth/password/change/';
  static const String resetPassword  = '/auth/password/reset/';

  // ── Utilisateurs ──────────────────────────────────────────────────────────
  static const String me      = '/users/me/';
  static const String profile = '/users/profile/';

  // ── Catalogue ─────────────────────────────────────────────────────────────
  static const String catalogue  = '/courses/';
  static const String categories = '/courses/categories/';

  // ── Formations (formateur) ────────────────────────────────────────────────
  static const String formationsManage = '/courses/manage/';

  // ── Inscriptions ──────────────────────────────────────────────────────────
  static const String enrollments = '/enrollments/';
  static const String webhook     = '/enrollments/webhook/';

  // ── Progression ───────────────────────────────────────────────────────────
  static const String progressFormations = '/progress/formations/';
  static const String progressLessons   = '/progress/lessons/';

  // ── Certificats ───────────────────────────────────────────────────────────
  static const String certificates = '/certificates/';
  static const String verifyCert   = '/certificates/verify/';

  // ── Dashboard ─────────────────────────────────────────────────────────────
  static const String dashboardStudent  = '/dashboard/student/';
  static const String dashboardFormateur = '/dashboard/formateur/';
  static const String dashboardAdmin    = '/dashboard/admin/';

  // ── Quiz ──────────────────────────────────────────────────────────────────
  // Les endpoints quiz utilisent quiz_id : /quizzes/<quiz_id>/attempt/
  static const String quizzes = '/quizzes/';

  // ── Helpers : construire les URLs dynamiques ───────────────────────────────

  /// URL de détail d'une formation : `/courses/<id>/`
  static String formationDetail(int id) => '/courses/$id/';

  /// Modules d'une formation : `/courses/<id>/modules/`
  static String formationModules(int id) => '/courses/$id/modules/';

  /// Détail d'un module : `/courses/modules/<id>/`
  static String moduleDetail(int id) => '/courses/modules/$id/';

  /// Leçons d'un module : `/courses/modules/<id>/lessons/`
  static String moduleLessons(int id) => '/courses/modules/$id/lessons/';

  /// Détail d'une leçon : `/courses/lessons/<id>/`
  static String lessonDetail(int id) => '/courses/lessons/$id/';

  /// Quiz d'un module : `/quizzes/modules/<module_id>/quiz/`
  static String moduleQuiz(int moduleId) => '/quizzes/modules/$moduleId/quiz/';

  /// Tenter un quiz (vue apprenant) : `/quizzes/<quiz_id>/attempt/`
  static String quizAttempt(int quizId) => '/quizzes/$quizId/attempt/';

  /// Soumettre un quiz : `/quizzes/<quiz_id>/submit/`
  static String quizSubmit(int quizId) => '/quizzes/$quizId/submit/';

  /// Historique des tentatives : `/quizzes/<quiz_id>/history/`
  static String quizHistory(int quizId) => '/quizzes/$quizId/history/';

  /// Progression dans une formation : `/progress/formations/<id>/`
  static String formationProgress(int id) => '/progress/formations/$id/';

  /// Reprendre une formation : `/progress/formations/<id>/resume/`
  static String formationResume(int id) => '/progress/formations/$id/resume/';

  /// Marquer une leçon terminée : `/progress/lessons/<id>/complete/`
  static String lessonComplete(int id) => '/progress/lessons/$id/complete/';

  /// Sauvegarder position vidéo : `/progress/lessons/<id>/video/`
  static String lessonVideoPosition(int id) => '/progress/lessons/$id/video/';

  /// Confirmer un paiement (admin) : `/enrollments/<id>/confirm/`
  static String enrollmentConfirm(int id) => '/enrollments/$id/confirm/';

  /// Annuler une inscription : `/enrollments/<id>/cancel/`
  static String enrollmentCancel(int id) => '/enrollments/$id/cancel/';

  /// Télécharger un certificat PDF : `/certificates/<id>/download/`
  static String certificateDownload(String id) => '/certificates/$id/download/';

  /// Vérifier un certificat : `/certificates/verify/<code>/`
  static String certificateVerify(String code) => '/certificates/verify/$code/';
}
