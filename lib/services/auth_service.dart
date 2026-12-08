import 'package:supabase_flutter/supabase_flutter.dart';

import '../demo/demo_store.dart';

/// A message for the user that is not an error (e.g. "check your inbox").
class AuthNotice implements Exception {
  final String message;
  const AuthNotice(this.message);
  @override
  String toString() => message;
}

/// Account system: register, log in, reset password, log out (Supabase Auth).
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  GoTrueClient get _auth => Supabase.instance.client.auth;

  bool get _demo => DemoStore.enabled;

  /// The signed-in user's id, or null when logged out.
  Stream<String?> uidChanges() => _demo
      ? DemoStore.instance.watch(() => DemoStore.instance.currentUid)
      : _auth.onAuthStateChange.map((s) => s.session?.user.id).distinct();

  String get currentDisplayName => _demo
      ? ''
      : (_auth.currentUser?.userMetadata?['name'] as String? ?? '');

  String get currentEmail => _demo ? '' : (_auth.currentUser?.email ?? '');

  Future<void> signIn({required String email, required String password}) async {
    if (_demo) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      DemoStore.instance.signIn(email);
      return;
    }
    await _auth.signInWithPassword(email: email.trim(), password: password);
  }

  /// Creates the account. The `profiles` row is created by a database
  /// trigger from the `name` metadata, so this works even when Supabase
  /// requires email confirmation before the first sign-in.
  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (_demo) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      DemoStore.instance.register(name, email);
      return;
    }
    final res = await _auth.signUp(
      email: email.trim(),
      password: password,
      data: {'name': name.trim()},
    );
    // With email confirmation on, an existing address comes back as a user
    // with no identities instead of an error.
    if (res.user != null && (res.user!.identities ?? const []).isEmpty) {
      throw const AuthNotice('An account already exists for that email.');
    }
    if (res.session == null) {
      throw const AuthNotice(
          'Account created! Check your email and click the confirmation link, then log in.');
    }
  }

  Future<void> sendPasswordReset(String email) async {
    if (_demo) return;
    await _auth.resetPasswordForEmail(email.trim());
  }

  Future<void> signOut() async {
    if (_demo) {
      DemoStore.instance.signOut();
      return;
    }
    await _auth.signOut();
  }

  /// Turns Supabase errors into messages a student can act on.
  static String friendlyError(Object error) {
    if (error is AuthNotice) return error.message;
    if (error is AuthRetryableFetchException) {
      return 'No internet connection. Check your network and try again.';
    }
    if (error is AuthException) {
      switch (error.code) {
        case 'email_address_invalid':
        case 'validation_failed':
          return 'That email address doesn\'t look right.';
        case 'invalid_credentials':
          return 'Incorrect email or password.';
        case 'email_not_confirmed':
          return 'Please confirm your email first (check your inbox).';
        case 'user_already_exists':
        case 'email_exists':
          return 'An account already exists for that email.';
        case 'weak_password':
          return 'Please choose a stronger password (at least 6 characters).';
        case 'over_request_rate_limit':
        case 'over_email_send_rate_limit':
          return 'Too many attempts. Please wait a moment and try again.';
        case 'user_banned':
          return 'This account has been disabled.';
        default:
          return error.message;
      }
    }
    if (error is PostgrestException) return error.message;
    return 'Something went wrong. Please try again.';
  }
}
