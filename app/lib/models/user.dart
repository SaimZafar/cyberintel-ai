enum UserRole {
  analyst,
  admin;

  static UserRole fromString(String role) {
    return role.toLowerCase() == 'admin' ? UserRole.admin : UserRole.analyst;
  }

  String get label => this == UserRole.admin ? 'admin' : 'analyst';
  String get displayTitle => this == UserRole.admin ? 'Security Administrator' : 'Security Analyst';
}

class User {
  final int id;
  final String name;
  final String email;
  final UserRole role;

  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  bool get isAdmin => role == UserRole.admin;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: UserRole.fromString(json['role'] as String? ?? 'analyst'),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role.label,
      };

  User copyWith({
    int? id,
    String? name,
    String? email,
    UserRole? role,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
    );
  }
}
