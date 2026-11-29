import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';

/// Authenticated user identity returned by [AuthGateway].
class AuthSessionUser extends Equatable {
  const AuthSessionUser({
    required this.uid,
    required this.email,
    required this.displayName,
  });

  final String uid;
  final String email;
  final String displayName;

  @override
  List<Object?> get props => [uid, email, displayName];
}

class AuthFailureException implements Exception {
  const AuthFailureException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Gateway abstraction so production uses Firebase Auth + Google Sign-In while
/// offline tests and desktop previews can use [LocalFallbackAuthGateway].
abstract interface class AuthGateway {
  AuthSessionUser? get currentUser;

  /// Waits briefly for persisted auth state hydration on cold start.
  Future<AuthSessionUser?> waitForCurrentUser();

  Future<AuthSessionUser> signInWithEmail(String email, String password);

  Future<AuthSessionUser> registerWithEmail(
    String name,
    String email,
    String password,
  );

  Future<AuthSessionUser> signInWithGoogle();

  Future<void> signOut();

  Future<void> deleteAccount();
}

/// Real Firebase Auth + Gmail Google Sign-In (google_sign_in 7.2.0 API).
class FirebaseAuthGateway implements AuthGateway {
  FirebaseAuthGateway({
    FirebaseAuth? auth,
    this.serverClientId,
  }) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;
  final String? serverClientId;
  bool _googleInitialized = false;

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized || kIsWeb) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: serverClientId,
    );
    _googleInitialized = true;
  }

  @override
  AuthSessionUser? get currentUser => _mapUser(_auth.currentUser);

  @override
  Future<AuthSessionUser?> waitForCurrentUser() async {
    final existing = _auth.currentUser;
    if (existing != null) return _mapUser(existing);
    try {
      final user = await _auth
          .authStateChanges()
          .first
          .timeout(const Duration(seconds: 2), onTimeout: () => _auth.currentUser);
      return _mapUser(user);
    } catch (_) {
      return _mapUser(_auth.currentUser);
    }
  }

  @override
  Future<AuthSessionUser> signInWithEmail(
    String email,
    String password,
  ) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final mapped = _mapUser(cred.user);
      if (mapped == null) {
        throw const AuthFailureException('تعذر استرجاع بيانات الحساب.');
      }
      return mapped;
    } on FirebaseAuthException catch (e) {
      throw AuthFailureException(_mapFirebaseError(e));
    }
  }

  @override
  Future<AuthSessionUser> registerWithEmail(
    String name,
    String email,
    String password,
  ) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await cred.user?.updateDisplayName(name.trim());
      await cred.user?.reload();
      final mapped = _mapUser(_auth.currentUser ?? cred.user);
      if (mapped == null) {
        throw const AuthFailureException('تعذر إنشاء الحساب في Firebase.');
      }
      return AuthSessionUser(
        uid: mapped.uid,
        email: mapped.email,
        displayName:
            mapped.displayName.isNotEmpty ? mapped.displayName : name.trim(),
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailureException(_mapFirebaseError(e));
    }
  }

  @override
  Future<AuthSessionUser> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        final cred = await _auth.signInWithPopup(GoogleAuthProvider());
        final mapped = _mapUser(cred.user);
        if (mapped == null) {
          throw const AuthFailureException('تعذر تسجيل الدخول بحساب Google.');
        }
        return mapped;
      }

      await _ensureGoogleInitialized();
      final googleUser = await GoogleSignIn.instance.authenticate();
      final googleAuth = googleUser.authentication;

      if (googleAuth.idToken == null || googleAuth.idToken!.isEmpty) {
        throw const AuthFailureException(
          'تعذر الحصول على رمز التحقق من Google (idToken).',
        );
      }

      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );
      final cred = await _auth.signInWithCredential(credential);
      final mapped = _mapUser(cred.user);
      if (mapped == null) {
        throw const AuthFailureException('تعذر إكمال تسجيل الدخول بـ Google.');
      }
      return mapped;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthFailureException('تم إلغاء تسجيل الدخول بحساب Google.');
      }
      throw AuthFailureException(
        'تعذر الاتصال بحساب Google (${e.code.name}).',
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailureException(_mapFirebaseError(e));
    }
  }

  @override
  Future<void> signOut() async {
    if (!kIsWeb && _googleInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
    await _auth.signOut();
  }

  @override
  Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) return;
    try {
      await user.delete();
      if (!kIsWeb && _googleInitialized) {
        try {
          await GoogleSignIn.instance.signOut();
        } catch (_) {}
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        throw const AuthFailureException(
          'لدواعي الأمان، يرجى تسجيل الخروج ثم تسجيل الدخول مجدداً قبل حذف الحساب.',
        );
      }
      throw AuthFailureException(_mapFirebaseError(e));
    }
  }

  AuthSessionUser? _mapUser(User? user) {
    if (user == null) return null;
    final email = user.email ?? '';
    final name = user.displayName?.trim().isNotEmpty == true
        ? user.displayName!.trim()
        : (email.isNotEmpty ? email.split('@').first : 'بطل NutriVision');
    return AuthSessionUser(
      uid: user.uid,
      email: email,
      displayName: name,
    );
  }

  String _mapFirebaseError(FirebaseAuthException e) {
    return switch (e.code) {
      'user-not-found' => 'لا يوجد حساب مسجل بهذا البريد الإلكتروني.',
      'wrong-password' ||
      'invalid-credential' =>
        'البريد الإلكتروني أو كلمة المرور غير صحيحة.',
      'email-already-in-use' => 'هذا البريد الإلكتروني مستخدم بالفعل.',
      'weak-password' => 'كلمة المرور ضعيفة جداً. استخدم 6 أحرف على الأقل.',
      'invalid-email' => 'صيغة البريد الإلكتروني غير صحيحة.',
      'network-request-failed' =>
        'تعذر الاتصال بالإنترنت. تحقق من الشبكة وحاول مرة أخرى.',
      'too-many-requests' =>
        'تمت محاولة تسجيل الدخول مرات كثيرة. حاول لاحقاً.',
      _ => 'خطأ في المصادقة: ${e.message ?? e.code}',
    };
  }
}

/// Offline / test fallback gateway when Firebase is unavailable.
class LocalFallbackAuthGateway implements AuthGateway {
  AuthSessionUser? _user;

  @override
  AuthSessionUser? get currentUser => _user;

  @override
  Future<AuthSessionUser?> waitForCurrentUser() async => _user;

  @override
  Future<AuthSessionUser> signInWithEmail(
    String email,
    String password,
  ) async {
    _user = AuthSessionUser(
      uid: 'local_${email.trim().hashCode}',
      email: email.trim(),
      displayName: email.trim().split('@').first,
    );
    return _user!;
  }

  @override
  Future<AuthSessionUser> registerWithEmail(
    String name,
    String email,
    String password,
  ) async {
    _user = AuthSessionUser(
      uid: 'local_${email.trim().hashCode}',
      email: email.trim(),
      displayName: name.trim(),
    );
    return _user!;
  }

  @override
  Future<AuthSessionUser> signInWithGoogle() async {
    _user = const AuthSessionUser(
      uid: 'local_google_user',
      email: 'user@nutrivision.app',
      displayName: 'NutriVision User',
    );
    return _user!;
  }

  @override
  Future<void> signOut() async {
    _user = null;
  }

  @override
  Future<void> deleteAccount() async {
    _user = null;
  }
}
