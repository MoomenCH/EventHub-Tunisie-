import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../services/auth_service.dart';

/// Session state: who is signed in, with which role, guest or member.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service);

  final AuthService _service;

  UserAccount? get user => _service.session;

  /// Email that owns the tickets and reviews; empty for a guest.
  String get accountEmail => _service.session?.email ?? '';
  bool get isSignedIn => _service.isSignedIn;
  bool get isGuest => _service.isGuest;
  bool get isOrganizer => _service.session?.role == UserRole.organizer;
  bool get isAdmin => _service.session?.role == UserRole.admin;
  String get displayName =>
      _service.session?.fullName ??
      (_service.isGuest ? 'Invité' : 'Nouveau membre');
  String get firstName => _service.session?.firstName ?? 'Vous';

  AuthResult signIn({required String email, required String password}) {
    final result = _service.signIn(email: email, password: password);
    notifyListeners();
    return result;
  }

  AuthResult signInAsGuest() {
    final result = _service.signInAsGuest();
    notifyListeners();
    return result;
  }

  AuthResult register({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
    String phone = '',
  }) {
    final result = _service.register(
      fullName: fullName,
      email: email,
      password: password,
      role: role,
      phone: phone,
    );
    notifyListeners();
    return result;
  }

  void signOut() {
    _service.signOut();
    notifyListeners();
  }

  void switchRole(UserRole role) {
    _service.switchRole(role);
    notifyListeners();
  }
}
