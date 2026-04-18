/// Modèle inscription avec paiement intégré.
class EnrollmentModel {
  final int id;
  final int formationId;
  final String formationTitre;
  final String? formationImage;
  final String status;        // pending / active / completed / cancelled
  final String enrolledAt;
  final PaymentModel? payment;

  const EnrollmentModel({
    required this.id,
    required this.formationId,
    required this.formationTitre,
    this.formationImage,
    required this.status,
    required this.enrolledAt,
    this.payment,
  });

  factory EnrollmentModel.fromJson(Map<String, dynamic> json) {
    final paymentJson = json['payment'] as Map<String, dynamic>?;
    return EnrollmentModel(
      id: json['id'] as int,
      formationId: json['formation'] as int? ?? 0,
      formationTitre: json['formation_titre'] as String? ?? '',
      formationImage: json['formation_image'] as String?,
      status: json['status'] as String? ?? 'pending',
      enrolledAt: json['enrolled_at'] as String? ?? '',
      payment: paymentJson != null ? PaymentModel.fromJson(paymentJson) : null,
    );
  }

  bool get isActive    => status == 'active';
  bool get isCompleted => status == 'completed';
  bool get isPending   => status == 'pending';
}

class PaymentModel {
  final int id;
  final num amount;
  final String currency;
  final String provider;    // orange_money / mtn_momo
  final String phoneNumber;
  final String paymentStatus; // pending / success / failed
  final bool isPaid;

  const PaymentModel({
    required this.id,
    required this.amount,
    required this.currency,
    required this.provider,
    required this.phoneNumber,
    required this.paymentStatus,
    required this.isPaid,
  });

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    return PaymentModel(
      id: json['id'] as int,
      amount: num.tryParse(json['amount'].toString()) ?? 0,
      currency: json['currency'] as String? ?? 'XAF',
      provider: json['provider'] as String? ?? '',
      phoneNumber: json['phone_number'] as String? ?? '',
      paymentStatus: json['payment_status'] as String? ?? 'pending',
      isPaid: json['is_paid'] as bool? ?? false,
    );
  }
}
