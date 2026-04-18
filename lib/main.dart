import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'core/constants/app_constants.dart';
import 'core/router/app_router.dart';

void main() {
  runApp(
    // ProviderScope est obligatoire pour que Riverpod fonctionne dans toute l'app.
    const ProviderScope(child: EfgLearningApp()),
  );
}

class EfgLearningApp extends ConsumerWidget {
  const EfgLearningApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // GoRouter est fourni par le provider Riverpod (accès au token, auth redirect).
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'EFG Learning',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      theme: _buildTheme(),
    );
  }

  ThemeData _buildTheme() {
    // Poppins comme police principale (moderne et lisible sur mobile)
    final base = ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        secondary: AppColors.accent,
        surface: AppColors.surface,
        error: AppColors.error,
      ),
      scaffoldBackgroundColor: AppColors.background,
      useMaterial3: true,
    );

    return base.copyWith(
      textTheme: GoogleFonts.poppinsTextTheme(base.textTheme),
      // Champs de saisie uniformes dans toute l'app
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: AppRadius.button,
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.button,
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.button,
          borderSide:
              const BorderSide(color: AppColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.button,
          borderSide: const BorderSide(color: AppColors.error),
        ),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: AppSpacing.md),
      ),
      // Cards avec ombre légère
      cardTheme: const CardThemeData(
        color: AppColors.surface,
        shadowColor: AppColors.cardShadow,
        elevation: 2,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
    );
  }
}
