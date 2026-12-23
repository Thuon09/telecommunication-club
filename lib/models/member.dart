/// A person who has signed up to join the Telecommunication Club.
class Member {
  const Member({
    required this.fullName,
    required this.email,
    required this.interest,
    required this.experience,
    required this.goals,
    required this.newsletter,
    required this.joinedAt,
    this.phone = '',
  });

  final String fullName;
  final String email;
  final String phone;
  final String interest;
  final String experience;
  final String goals;
  final bool newsletter;
  final DateTime joinedAt;

  Map<String, Object?> toJson() {
    return {
      'fullName': fullName,
      'email': email,
      'phone': phone,
      'interest': interest,
      'experience': experience,
      'goals': goals,
      'newsletter': newsletter,
      'joinedAt': joinedAt.toIso8601String(),
    };
  }

  factory Member.fromJson(Map<String, Object?> json) {
    return Member(
      fullName: json['fullName'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      interest: json['interest'] as String? ?? '',
      experience: json['experience'] as String? ?? '',
      goals: json['goals'] as String? ?? '',
      newsletter: json['newsletter'] as bool? ?? false,
      joinedAt:
          DateTime.tryParse(json['joinedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// Outcome of a membership registration attempt.
enum RegistrationStatus { created, alreadyMember, failed }

class RegistrationResult {
  const RegistrationResult({
    required this.status,
    this.member,
    this.message,
  });

  final RegistrationStatus status;
  final Member? member;
  final String? message;

  bool get isSuccess => status == RegistrationStatus.created;
}
