import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../shared/models/formation_model.dart';
import '../../../../core/utils/formatters.dart';
import '../../../catalogue/presentation/screens/formation_detail_screen.dart';
import '../../data/enrollment_repository.dart';

/// Écran d'inscription à une formation avec paiement Mobile Money.
class EnrollmentScreen extends ConsumerStatefulWidget {
  final int formationId;

  const EnrollmentScreen({super.key, required this.formationId});

  @override
  ConsumerState<EnrollmentScreen> createState() => _EnrollmentScreenState();
}

class _EnrollmentScreenState extends ConsumerState<EnrollmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  String _selectedProvider = PaymentProvider.orangeMoney;
  bool _isLoading = false;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _enroll(FormationModel formation) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      await ref.read(enrollmentRepositoryProvider).enroll(
            formationId: widget.formationId,
            phoneNumber: formation.isFree ? '' : _phoneController.text.trim(),
            provider: formation.isFree ? '' : _selectedProvider,
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(formation.isFree
                ? 'Inscription réussie ! Bonne formation.'
                : 'Paiement initié. Confirmez sur votre téléphone.'),
            backgroundColor: AppColors.success,
          ),
        );
        context.go('/formations/${widget.formationId}/modules');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Réutilise le même provider que FormationDetailScreen (évite un double fetch)
    final formationAsync = ref.watch(formationDetailProvider(widget.formationId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: const Text("S'inscrire"),
      ),
      body: formationAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (formation) => SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Résumé de la formation
                Card(
                  shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.card),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(formation.titre,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                                '${formation.lessonsCount} leçons · ${formation.modulesCount} modules',
                                style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13)),
                            Text(
                              Formatters.price(formation.prix),
                              style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.accent),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                if (formation.isFree) ...[
                  // Formation gratuite : pas de formulaire de paiement
                  const Card(
                    color: Color(0xFFE8F5E9),
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.md),
                      child: Row(
                        children: [
                          Icon(Icons.card_giftcard, color: AppColors.success),
                          SizedBox(width: AppSpacing.sm),
                          Text('Formation gratuite — accès immédiat',
                              style: TextStyle(color: AppColors.success)),
                        ],
                      ),
                    ),
                  ),
                ] else ...[
                  // Formulaire paiement Mobile Money
                  const Text('Paiement Mobile Money',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: AppSpacing.md),
                  // Choix du provider
                  Row(
                    children: [
                      Expanded(
                        child: _ProviderCard(
                          label: 'Orange Money',
                          value: PaymentProvider.orangeMoney,
                          selected:
                              _selectedProvider == PaymentProvider.orangeMoney,
                          color: Colors.orange,
                          onTap: () => setState(() => _selectedProvider =
                              PaymentProvider.orangeMoney),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _ProviderCard(
                          label: 'MTN MoMo',
                          value: PaymentProvider.mtnMomo,
                          selected:
                              _selectedProvider == PaymentProvider.mtnMomo,
                          color: Colors.yellow[700]!,
                          onTap: () => setState(() =>
                              _selectedProvider = PaymentProvider.mtnMomo),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  // Numéro de téléphone
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Numéro de téléphone',
                      prefixIcon: Icon(Icons.phone),
                      hintText: 'Ex: 699000000',
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Numéro requis';
                      if (v.length < 9) return 'Numéro invalide';
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                ElevatedButton(
                  onPressed: _isLoading ? null : () => _enroll(formation),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md),
                    shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.button),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : Text(
                          formation.isFree
                              ? "S'inscrire gratuitement"
                              : "Payer ${Formatters.price(formation.prix)}",
                          style: const TextStyle(fontSize: 16)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProviderCard extends StatelessWidget {
  final String label;
  final String value;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _ProviderCard({
    required this.label,
    required this.value,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppDuration.fast,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          borderRadius: AppRadius.card,
          border: Border.all(
            color: selected ? color : AppColors.divider,
            width: selected ? 2 : 1,
          ),
          color: selected ? color.withValues(alpha: 0.05) : AppColors.surface,
        ),
        child: Column(
          children: [
            Icon(Icons.phone_android, color: color, size: 32),
            const SizedBox(height: AppSpacing.xs),
            Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontWeight:
                        selected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 13)),
          ],
        ),
      ),
    );
  }
}
