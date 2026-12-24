/// User roles in the Telecom Club
enum UserRole {
  student,
  engineer,
  admin;

  static UserRole fromString(String value) {
    return UserRole.values.firstWhere(
      (e) => e.value == value,
      orElse: () => UserRole.student,
    );
  }

  String get value => name;

  String get displayName {
    switch (this) {
      case UserRole.student:
        return 'Student';
      case UserRole.engineer:
        return 'Engineer';
      case UserRole.admin:
        return 'Admin';
    }
  }

  bool get canUploadResources =>
      this == UserRole.engineer || this == UserRole.admin;
  bool get canPublishArticles =>
      this == UserRole.engineer || this == UserRole.admin;
  bool get canManageContent => this == UserRole.admin;
  bool get canManageUsers => this == UserRole.admin;
}

/// User Profile extending Supabase Auth
class UserProfile {
  final String id; // Matches Supabase auth.users.id
  final String email;
  final String? username;
  final String? fullName;
  final String? avatarUrl;
  final String? bio;
  final UserRole role;
  final int? academicYear;
  final String? professionalStatus;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserProfile({
    required this.id,
    required this.email,
    this.username,
    this.fullName,
    this.avatarUrl,
    this.bio,
    this.role = UserRole.student,
    this.academicYear,
    this.professionalStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      email: json['email'] as String? ?? '',
      username: json['username'] as String?,
      fullName: json['full_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      bio: json['bio'] as String?,
      role: UserRole.fromString(json['role'] as String? ?? 'student'),
      academicYear: json['academic_year'] as int?,
      professionalStatus: json['professional_status'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'username': username,
      'full_name': fullName,
      'avatar_url': avatarUrl,
      'bio': bio,
      'role': role.value,
      'academic_year': academicYear,
      'professional_status': professionalStatus,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  UserProfile copyWith({
    String? id,
    String? email,
    String? username,
    String? fullName,
    String? avatarUrl,
    String? bio,
    UserRole? role,
    int? academicYear,
    String? professionalStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      email: email ?? this.email,
      username: username ?? this.username,
      fullName: fullName ?? this.fullName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bio: bio ?? this.bio,
      role: role ?? this.role,
      academicYear: academicYear ?? this.academicYear,
      professionalStatus: professionalStatus ?? this.professionalStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  String get displayName => fullName ?? username ?? email.split('@').first;
  String get initials {
    final name = displayName;
    final parts = name.split(' ');
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return name.substring(0, 2).toUpperCase();
  }

  bool get isAdmin => role == UserRole.admin;
  bool get isEngineer => role == UserRole.engineer;
  bool get isStudent => role == UserRole.student;
  bool get canPublishArticles => role.canPublishArticles;
  bool get canUploadResources => role.canUploadResources;
}

/// Registration data for new users
class RegistrationData {
  final String email;
  final String username;
  final String fullName;
  final String password;
  final String confirmPassword;

  RegistrationData({
    required this.email,
    required this.username,
    required this.fullName,
    required this.password,
    required this.confirmPassword,
  });

  bool get isValid {
    if (email.isEmpty || !email.contains('@')) return false;
    if (username.isEmpty || username.length < 3) return false;
    if (fullName.isEmpty) return false;
    if (password.length < 8) return false;
    if (password != confirmPassword) return false;
    return true;
  }

  String? get validationError {
    if (email.isEmpty || !email.contains('@'))
      return 'Please enter a valid email address';
    if (username.isEmpty || username.length < 3)
      return 'Username must be at least 3 characters';
    if (fullName.isEmpty) return 'Please enter your full name';
    if (password.length < 8) return 'Password must be at least 8 characters';
    if (password != confirmPassword) return 'Passwords do not match';
    return null;
  }
}

/// Login data
class LoginData {
  final String email;
  final String password;

  LoginData({required this.email, required this.password});

  bool get isValid => email.isNotEmpty && password.isNotEmpty;
}
