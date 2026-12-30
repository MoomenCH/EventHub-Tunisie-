import '../models/models.dart';

class AuthResult {
  const AuthResult.success(this.user) : error = null;
  const AuthResult.failure(String this.error) : user = null;

  final UserAccount? user;
  final String? error;

  bool get isSuccess => user != null;
}

/// Credentials and role rules for the demo. No backend: accounts live in
/// memory for the current session.
class AuthService {
  AuthService()
    : _directory = Map<String, UserAccount>.of(_kDemoDirectory),
      _passwords = {
        for (final email in _kDemoDirectory.keys) email: demoPassword,
      };

  final Map<String, UserAccount> _directory;

  /// Kept in clear only because nothing leaves this device's memory; a real
  /// backend must store salted hashes.
  final Map<String, String> _passwords;
  UserAccount? _session;

  UserAccount? get session => _session;
  bool get isSignedIn => _session != null;

  static const demoEmail = 'moomen@eventhub.tn';
  static const demoPassword = 'eventhub2026';

  bool isRegistered(String email) => _directory.containsKey(_normalize(email));

  static String _normalize(String email) => email.trim().toLowerCase();

  static bool hasValidEmail(String email) =>
      RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$').hasMatch(email.trim());

  static bool hasValidPassword(String password) => password.length >= 6;

  AuthResult signIn({required String email, required String password}) {
    final key = _normalize(email);
    if (!hasValidEmail(key)) {
      return const AuthResult.failure('Adresse email invalide');
    }
    if (!hasValidPassword(password)) {
      return const AuthResult.failure('Mot de passe : 6 caractères minimum');
    }
    final account = _directory[key];
    // Same message in both cases, so it does not reveal who has an account.
    if (account == null || _passwords[key] != password) {
      return const AuthResult.failure('Email ou mot de passe incorrect');
    }
    _session = account;
    return AuthResult.success(account);
  }

  /// Guest browsing: a session without an account, so tickets stay empty.
  AuthResult signInAsGuest() {
    _session = const UserAccount(
      fullName: 'Invité',
      email: '',
      role: UserRole.attendee,
    );
    return AuthResult.success(_session!);
  }

  AuthResult register({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
    String phone = '',
  }) {
    if (fullName.trim().length < 3) {
      return const AuthResult.failure('Nom complet requis');
    }
    if (!hasValidEmail(email)) {
      return const AuthResult.failure('Adresse email invalide');
    }
    if (!hasValidPassword(password)) {
      return const AuthResult.failure('Mot de passe : 6 caractères minimum');
    }
    final key = _normalize(email);
    if (_directory.containsKey(key)) {
      return const AuthResult.failure('Ce compte existe déjà');
    }
    final account = UserAccount(
      fullName: fullName.trim(),
      email: key,
      role: role,
      phone: phone,
    );
    _directory[key] = account;
    _passwords[key] = password;
    _session = account;
    return AuthResult.success(account);
  }

  void signOut() => _session = null;

  UserAccount? switchRole(UserRole role) {
    final current = _session;
    if (current == null) return null;
    // Nobody promotes themselves to administrator.
    if (role == UserRole.admin && current.role != UserRole.admin) return null;
    final updated = current.copyWith(role: role);
    _session = updated;
    if (current.email.isNotEmpty) {
      _directory[_normalize(current.email)] = updated;
    }
    return updated;
  }

  bool get isGuest => _session?.email.isEmpty ?? true;
}

final _kDemoDirectory = <String, UserAccount>{
  AuthService.demoEmail: const UserAccount(
    fullName: 'Yassine Ben Salem',
    email: AuthService.demoEmail,
    role: UserRole.attendee,
  ),
  'organisateur@eventhub.tn': const UserAccount(
    fullName: 'Festival de Carthage',
    email: 'organisateur@eventhub.tn',
    role: UserRole.organizer,
  ),
  'admin@eventhub.tn': const UserAccount(
    fullName: 'Sonia Trabelsi',
    email: 'admin@eventhub.tn',
    role: UserRole.admin,
  ),
};
