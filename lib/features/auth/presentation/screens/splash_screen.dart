import 'package:flutter/material.dart';
import '../../../../core/constants/app_constants.dart';

/// Écran de démarrage affiché pendant la vérification du token JWT.
/// La redirection est entièrement gérée par GoRouter (refreshListenable + redirect).
/// Cet écran se contente d'afficher le logo et un indicateur de chargement.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.school, size: 80, color: Colors.white),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'EFG Learning',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppSpacing.xs),
            const Text(
              'Votre plateforme de formation',
              style: TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: AppSpacing.xxl),
            const CircularProgressIndicator(color: AppColors.accent),
          ],
        ),
      ),
    );
  }
}
