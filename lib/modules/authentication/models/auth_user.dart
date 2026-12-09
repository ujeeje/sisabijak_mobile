class AuthUser {
  final int id;
  final String username;
  final String email;
  final String firstName;
  final String lastName;
  final String role;
  final String profilePhotoUrl;
  final bool isStaff;
  final bool isSuperuser;

  const AuthUser({
    required this.id,
    required this.username,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.role,
    this.profilePhotoUrl = '',
    required this.isStaff,
    required this.isSuperuser,
  });

  bool get isConsumer => role == 'consumer';
  bool get isMerchant => role == 'merchant';
  bool get isAdmin => role == 'admin';

  AuthUser copyWith({
    int? id,
    String? username,
    String? email,
    String? firstName,
    String? lastName,
    String? role,
    String? profilePhotoUrl,
    bool? isStaff,
    bool? isSuperuser,
  }) {
    return AuthUser(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      role: role ?? this.role,
      profilePhotoUrl: profilePhotoUrl ?? this.profilePhotoUrl,
      isStaff: isStaff ?? this.isStaff,
      isSuperuser: isSuperuser ?? this.isSuperuser,
    );
  }

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: (json['username'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      firstName: (json['first_name'] ?? '').toString(),
      lastName: (json['last_name'] ?? '').toString(),
      role: (json['role'] ?? 'consumer').toString().toLowerCase(),
      profilePhotoUrl: (json['profile_photo_url'] ?? '').toString().trim(),
      isStaff: json['is_staff'] == true,
      isSuperuser: json['is_superuser'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'email': email,
    'first_name': firstName,
    'last_name': lastName,
    'role': role,
    'profile_photo_url': profilePhotoUrl,
    'is_staff': isStaff,
    'is_superuser': isSuperuser,
  };
}

class AuthResponse {
  final bool status;
  final String message;
  final String? token;
  final String? username;
  final String? role;
  final bool isAuthenticated;
  final AuthUser? user;
  final Map<String, dynamic>? errors;

  const AuthResponse({
    required this.status,
    required this.message,
    this.token,
    this.username,
    this.role,
    this.isAuthenticated = false,
    this.user,
    this.errors,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    final userJson = json['user'];
    final user = userJson is Map<String, dynamic>
        ? AuthUser.fromJson(userJson)
        : null;
    return AuthResponse(
      status: json['status'] == true,
      message: (json['message'] ?? '').toString(),
      token: json['token']?.toString(),
      username: json['username']?.toString() ?? user?.username,
      role: json['role']?.toString() ?? user?.role,
      isAuthenticated:
          json['is_authenticated'] == true || json['status'] == true,
      user: user,
      errors: json['errors'] is Map<String, dynamic>
          ? json['errors'] as Map<String, dynamic>
          : null,
    );
  }
}
