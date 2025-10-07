enum UserRole {
  admin('Администратор'),
  courier('Курьер');

  final String displayName;
  const UserRole(this.displayName);
}

class User {
  final String id;
  final String username;
  final String fullName;
  final UserRole role;

  const User({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
  });

  User copyWith({
    String? id,
    String? username,
    String? fullName,
    UserRole? role,
  }) {
    return User(
      id: id ?? this.id,
      username: username ?? this.username,
      fullName: fullName ?? this.fullName,
      role: role ?? this.role,
    );
  }
}