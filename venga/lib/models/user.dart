enum UserRole { user, admin }

class AppUser {
  final String id;
  final String email;
  final String displayName;
  final UserRole role;

  const AppUser({
    required this.id, 
    required this.email, 
    required this.displayName,
    this.role = UserRole.user,
  });

  bool get isAdmin => role == UserRole.admin;

  Map<String, dynamic> toMap() => {
        'id': id,
        'email': email,
        'displayName': displayName,
        'role': role.name,
      };

  factory AppUser.fromMap(Map map) => AppUser(
        id: map['id'],
        email: map['email'],
        displayName: map['displayName'] ?? '',
        role: UserRole.values.firstWhere(
          (r) => r.name == map['role'],
          orElse: () => UserRole.user,
        ),
      );
}


