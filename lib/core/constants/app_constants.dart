import 'package:flutter/material.dart';

/// Couleurs, styles et constantes visuelles de l'app EFG Learning.
class AppColors {
  AppColors._();

  // Palette principale (bleu académique)
  static const Color primary       = Color(0xFF1E3A5F); // Bleu foncé
  static const Color primaryLight  = Color(0xFF2E5C9A); // Bleu moyen
  static const Color accent        = Color(0xFFD4A017); // Or/Ambre
  static const Color success       = Color(0xFF27AE60); // Vert
  static const Color error         = Color(0xFFE74C3C); // Rouge
  static const Color warning       = Color(0xFFF39C12); // Orange

  // Neutres
  static const Color background    = Color(0xFFF8F9FA);
  static const Color surface       = Color(0xFFFFFFFF);
  static const Color textPrimary   = Color(0xFF2C3E50);
  static const Color textSecondary = Color(0xFF7F8C8D);
  static const Color divider       = Color(0xFFECF0F1);
  static const Color cardShadow    = Color(0x1A000000); // Noir 10% opacity
}

/// Espacements standards (multiples de 4 pour cohérence)
class AppSpacing {
  AppSpacing._();

  static const double xs  = 4.0;
  static const double sm  = 8.0;
  static const double md  = 16.0;
  static const double lg  = 24.0;
  static const double xl  = 32.0;
  static const double xxl = 48.0;
}

/// Rayons de bordure standardisés
class AppRadius {
  AppRadius._();

  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const BorderRadius card = BorderRadius.all(Radius.circular(md));
  static const BorderRadius button = BorderRadius.all(Radius.circular(sm));
}

/// Durées d'animation
class AppDuration {
  AppDuration._();

  static const Duration fast   = Duration(milliseconds: 200);
  static const Duration normal = Duration(milliseconds: 350);
  static const Duration slow   = Duration(milliseconds: 600);
}

/// Clés de stockage (flutter_secure_storage et shared_preferences)
class StorageKeys {
  StorageKeys._();

  static const String accessToken  = 'access_token';
  static const String refreshToken = 'refresh_token';
  static const String userEmail    = 'user_email';
  static const String userRole     = 'user_role';
  static const String themeMode    = 'theme_mode';
}

/// Niveaux de formation (mêmes valeurs que le backend)
class FormationLevel {
  static const String debutant      = 'debutant';
  static const String intermediaire = 'intermediaire';
  static const String avance        = 'avance';

  /// Retourne le label français pour l'affichage
  static String label(String level) {
    switch (level) {
      case debutant:      return 'Débutant';
      case intermediaire: return 'Intermédiaire';
      case avance:        return 'Avancé';
      default:            return level;
    }
  }

  /// Retourne la couleur associée au niveau
  static Color color(String level) {
    switch (level) {
      case debutant:      return AppColors.success;
      case intermediaire: return AppColors.warning;
      case avance:        return AppColors.error;
      default:            return AppColors.textSecondary;
    }
  }
}

/// Types de contenu de leçon (mêmes valeurs que le backend)
class LessonContentType {
  static const String video = 'video';
  static const String pdf   = 'pdf';
  static const String text  = 'text';
}

/// Rôles utilisateur (mêmes valeurs que le backend)
class UserRole {
  static const String apprenant     = 'apprenant';
  static const String formateur     = 'formateur';
  static const String administrateur = 'administrateur';
}

/// Statuts d'inscription (mêmes valeurs que le backend)
class EnrollmentStatus {
  static const String pending   = 'pending';
  static const String active    = 'active';
  static const String completed = 'completed';
  static const String cancelled = 'cancelled';
}

/// Opérateurs Mobile Money
class PaymentProvider {
  static const String orangeMoney = 'orange_money';
  static const String mtnMomo     = 'mtn_momo';

  static String label(String provider) {
    switch (provider) {
      case orangeMoney: return 'Orange Money';
      case mtnMomo:     return 'MTN MoMo';
      default:          return provider;
    }
  }
}
