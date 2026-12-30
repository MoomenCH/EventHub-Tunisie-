import 'package:flutter/widgets.dart';

enum UserRole { attendee, organizer, admin }

class UserAccount {
  const UserAccount({
    required this.fullName,
    required this.email,
    required this.role,
    this.phone = '',
  });

  final String fullName;
  final String email;
  final UserRole role;
  final String phone;

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'E';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }

  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  /// Name shown publicly on a review: "Yassine S.".
  String get publicName {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.length < 2) return parts.first;
    return '${parts.first} ${parts.last.characters.first.toUpperCase()}.';
  }

  UserAccount copyWith({UserRole? role}) => UserAccount(
    fullName: fullName,
    email: email,
    role: role ?? this.role,
    phone: phone,
  );
}
