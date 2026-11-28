class UserModel {
  final int id;
  final String name;
  final String email;
  final String? avatar;
  final String role;
  final bool emailVerified;
  final String? pendingEmail;   // ← add this

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.avatar,
    required this.role,
    required this.emailVerified,
    this.pendingEmail,           // ← add this
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id:            json['id'] as int,
      name:          json['name'] as String,
      email:         json['email'] as String,
      avatar:        json['avatar'] as String?,
      role:          json['role'] as String? ?? 'user',
      emailVerified: json['email_verified'] as bool? ?? false,
      pendingEmail:  json['pending_email'] as String?,  // ← add this
    );
  }

  UserModel copyWith({
    String? name,
    String? email,
    String? avatar,
    String? pendingEmail,
  }) {
    return UserModel(
      id:            id,
      name:          name ?? this.name,
      email:         email ?? this.email,
      avatar:        avatar ?? this.avatar,
      role:          role,
      emailVerified: emailVerified,
      pendingEmail:  pendingEmail,
    );
  }
}