/// Modèle utilisateur — correspond à l'objet retourné par /api/users/me/
class UserModel {
  final String id;        // UUID
  final String email;
  final String firstName;
  final String lastName;
  final String role;      // apprenant / formateur / administrateur
  final bool isAlsoAdmin;
  final String? avatar;
  final String? phone;
  final String? bio;

  const UserModel({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.isAlsoAdmin,
    this.avatar,
    this.phone,
    this.bio,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final profile = json['profile'] as Map<String, dynamic>? ?? {};
    return UserModel(
      id: json['id'] as String,
      email: json['email'] as String,
      firstName: json['first_name'] as String? ?? '',
      lastName: json['last_name'] as String? ?? '',
      role: json['role'] as String? ?? 'apprenant',
      isAlsoAdmin: json['is_also_admin'] as bool? ?? false,
      avatar: profile['avatar'] as String?,
      phone: profile['phone'] as String?,
      bio: profile['bio'] as String?,
    );
  }

  String get fullName => '$firstName $lastName'.trim();
  bool get isApprenant => role == 'apprenant';
  bool get isFormateur => role == 'formateur' || isAlsoAdmin;
  bool get isAdministrateur => role == 'administrateur' || isAlsoAdmin;
}
