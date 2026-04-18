import 'package:intl/intl.dart';

/// Fonctions utilitaires de formatage (dates, prix, durées).
class Formatters {
  Formatters._();

  /// Formate un prix en XAF.
  /// Exemples : 15000 → "15 000 XAF" | 0 → "Gratuit"
  static String price(num amount) {
    if (amount == 0) return 'Gratuit';
    final formatter = NumberFormat('#,###', 'fr_FR');
    return '${formatter.format(amount)} XAF';
  }

  /// Formate une durée en minutes en texte lisible.
  /// Exemples : 90 → "1h 30min" | 45 → "45 min" | 0 → "--"
  static String duration(int minutes) {
    if (minutes <= 0) return '--';
    if (minutes < 60) return '$minutes min';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m > 0 ? '${h}h ${m}min' : '${h}h';
  }

  /// Formate une date ISO 8601 en date française courte.
  /// Exemple : "2024-06-15T10:30:00Z" → "15 juin 2024"
  static String date(String? isoDate) {
    if (isoDate == null) return '--';
    try {
      final dt = DateTime.parse(isoDate).toLocal();
      return DateFormat('d MMMM yyyy', 'fr_FR').format(dt);
    } catch (_) {
      return isoDate;
    }
  }

  /// Formate un pourcentage avec 1 décimale.
  /// Exemple : 66.666 → "66.7%"
  static String percent(num value) {
    return '${value.toStringAsFixed(1)}%';
  }

  /// Formate une position vidéo en secondes → "mm:ss"
  /// Exemple : 245 → "4:05"
  static String videoPosition(int seconds) {
    final m = seconds ~/ 60;
    final s = seconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}
