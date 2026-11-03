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
  AuthService({Map<String, UserAccount>? directory})
    : _directory = Map<String, UserAccount>.of(directory ?? _kDemoDirectory);

  final Map<String, UserAccount> _directory;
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
    final known = _directory[key];
    _session =
        known ??
        UserAccount(
          fullName: _nameFromEmail(key),
          email: key,
          role: UserRole.attendee,
        );
    _directory[key] = _session!;
    return AuthResult.success(_session!);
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
    _session = account;
    return AuthResult.success(account);
  }

  void signOut() => _session = null;

  UserAccount? switchRole(UserRole role) {
    final current = _session;
    if (current == null) return null;
    final updated = current.copyWith(role: role);
    _session = updated;
    if (current.email.isNotEmpty) {
      _directory[_normalize(current.email)] = updated;
    }
    return updated;
  }

  bool get isGuest => _session?.email.isEmpty ?? true;

  static String _nameFromEmail(String email) {
    final handle = email.split('@').first.replaceAll(RegExp(r'[._-]+'), ' ');
    return handle
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1))
        .join(' ');
  }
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
