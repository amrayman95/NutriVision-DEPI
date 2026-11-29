import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/firebase_auth_service.dart';
import '../../data/repositories/user_profile_repository.dart';
import '../../domain/entities/user_profile_entity.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.profile, {this.uid});

  final UserProfileEntity profile;
  final String? uid;

  @override
  List<Object?> get props => [profile, uid];
}

class AuthError extends AuthState {
  const AuthError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    required UserProfileRepository repository,
    required AuthGateway authGateway,
  }) : this._(
          repository: repository,
          authGateway: authGateway,
        );

  AuthCubit._({
    required this._repository,
    required this._authGateway,
  }) : super(const AuthInitial());

  final UserProfileRepository _repository;
  final AuthGateway _authGateway;
  StreamSubscription<UserProfileEntity?>? _profileSub;
  String? _watchingUid;

  /// Subscribes to live Cloud Firestore changes on the user's profile doc.
  void startProfileRealtimeSync(String uid) {
    if (uid.isEmpty || _watchingUid == uid) return;
    _profileSub?.cancel();
    _watchingUid = uid;
    _profileSub = _repository.watchRemoteProfile(uid).listen(
      (remote) async {
        if (remote == null || isClosed) return;
        await _repository.saveProfileLocally(remote);
        if (isClosed) return;
        final current = state;
        if (current is AuthAuthenticated &&
            current.uid == uid &&
            current.profile != remote) {
          emit(AuthAuthenticated(remote, uid: uid));
        }
      },
      onError: (Object e) {
        debugPrint('[AuthCubit] profile realtime sync error: $e');
      },
    );
  }

  void stopProfileRealtimeSync() {
    _profileSub?.cancel();
    _profileSub = null;
    _watchingUid = null;
  }

  Future<void> _wipeCacheIfAccountChanged(String newUid) async {
    final previousUid = _repository.getSavedUid();
    if (previousUid != null &&
        previousUid.isNotEmpty &&
        previousUid != newUid) {
      await _repository.clearSessionUserCache();
    }
  }

  Future<void> checkSession() async {
    final firebaseUser =
        await _authGateway.waitForCurrentUser() ?? _authGateway.currentUser;
    if (firebaseUser != null) {
      await _wipeCacheIfAccountChanged(firebaseUser.uid);
      await _repository.setSession(loggedIn: true, uid: firebaseUser.uid);

      // Emit cached local profile immediately so Splash never flashes LoginScreen
      // while Firestore refreshes in the background.
      final cached = _repository.getSavedProfile();
      if (cached != null && !isClosed) {
        emit(AuthAuthenticated(cached, uid: firebaseUser.uid));
      }

      final remote = await _repository.fetchRemoteProfile(firebaseUser.uid);
      final resolved = remote ??
          cached ??
          _repository.createDefaultProfile(
            name: firebaseUser.displayName,
            email: firebaseUser.email,
          );
      if (remote != null) {
        await _repository.saveProfileLocally(remote);
      } else if (cached == null) {
        await _repository.saveProfile(resolved, uid: firebaseUser.uid);
      }
      if (!isClosed && (cached == null || resolved != cached)) {
        emit(AuthAuthenticated(resolved, uid: firebaseUser.uid));
      }
      return;
    }

    if (_repository.isLoggedIn()) {
      final profile =
          _repository.getSavedProfile() ?? _repository.createDefaultProfile();
      if (!isClosed) {
        emit(AuthAuthenticated(profile, uid: _repository.getSavedUid()));
      }
    } else {
      if (!isClosed) emit(const AuthUnauthenticated());
    }
  }

  Future<void> loginWithEmail({
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty || !email.contains('@')) {
      emit(const AuthError('يرجى إدخال بريد إلكتروني صحيح.'));
      return;
    }
    if (password.length < 6) {
      emit(const AuthError('كلمة المرور يجب أن تكون 6 أحرف على الأقل.'));
      return;
    }

    emit(const AuthLoading());
    try {
      final sessionUser =
          await _authGateway.signInWithEmail(email.trim(), password);
      await _completeSignIn(sessionUser);
    } on AuthFailureException catch (e) {
      emit(AuthError(e.message));
    } catch (_) {
      emit(const AuthError('حدث خطأ غير متوقع أثناء تسجيل الدخول.'));
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (name.trim().length < 2) {
      emit(const AuthError('يرجى إدخال الاسم الكامل.'));
      return;
    }
    if (email.trim().isEmpty || !email.contains('@')) {
      emit(const AuthError('يرجى إدخال بريد إلكتروني صحيح.'));
      return;
    }
    if (password.length < 6) {
      emit(const AuthError('كلمة المرور يجب أن تكون 6 أحرف على الأقل.'));
      return;
    }

    emit(const AuthLoading());
    try {
      final sessionUser = await _authGateway.registerWithEmail(
        name.trim(),
        email.trim(),
        password,
      );
      await _wipeCacheIfAccountChanged(sessionUser.uid);
      final profile = _repository.createDefaultProfile(
        name: sessionUser.displayName,
        email: sessionUser.email,
      );
      await _repository.setSession(loggedIn: true, uid: sessionUser.uid);
      await _repository.saveProfile(profile, uid: sessionUser.uid);
      if (!isClosed) emit(AuthAuthenticated(profile, uid: sessionUser.uid));
    } on AuthFailureException catch (e) {
      emit(AuthError(e.message));
    } catch (_) {
      emit(const AuthError('حدث خطأ أثناء إنشاء الحساب.'));
    }
  }

  Future<void> signInWithGoogle() async {
    emit(const AuthLoading());
    try {
      final sessionUser = await _authGateway.signInWithGoogle();
      await _completeSignIn(sessionUser);
    } on AuthFailureException catch (e) {
      emit(AuthError(e.message));
    } catch (_) {
      emit(const AuthError('تعذر إتمام تسجيل الدخول بحساب Google.'));
    }
  }

  Future<void> _completeSignIn(AuthSessionUser sessionUser) async {
    await _wipeCacheIfAccountChanged(sessionUser.uid);
    final remote = await _repository.fetchRemoteProfile(sessionUser.uid);
    await _repository.setSession(loggedIn: true, uid: sessionUser.uid);

    if (remote != null) {
      await _repository.saveProfileLocally(remote);
      if (!isClosed) emit(AuthAuthenticated(remote, uid: sessionUser.uid));
      return;
    }

    final local = _repository.getSavedProfile();
    final profile = (local != null && local.email == sessionUser.email
            ? local
            : _repository.createDefaultProfile(
                name: sessionUser.displayName,
                email: sessionUser.email,
              ))
        .copyWith(
      email: sessionUser.email,
      name: sessionUser.displayName.isNotEmpty ? sessionUser.displayName : null,
    );

    await _repository.saveProfile(profile, uid: sessionUser.uid);
    if (!isClosed) emit(AuthAuthenticated(profile, uid: sessionUser.uid));
  }

  /// Refreshes the authenticated user's profile directly from Cloud Firestore.
  Future<void> refreshRemoteProfile() async {
    final uid = _authGateway.currentUser?.uid ?? _repository.getSavedUid();
    if (uid == null || uid.isEmpty) return;
    final remote = await _repository.fetchRemoteProfile(uid);
    if (remote != null) {
      await _repository.saveProfileLocally(remote);
      if (!isClosed) emit(AuthAuthenticated(remote, uid: uid));
    }
  }

  Future<void> updateSessionProfile(UserProfileEntity profile) async {
    final uid = _authGateway.currentUser?.uid ?? _repository.getSavedUid();
    await _repository.saveProfile(profile, uid: uid);
    if (!isClosed) emit(AuthAuthenticated(profile, uid: uid));
  }

  Future<void> logout() async {
    stopProfileRealtimeSync();
    await _authGateway.signOut();
    await _repository.logout();
    if (!isClosed) emit(const AuthUnauthenticated());
  }

  /// Permanently deletes cloud user records, Firebase Auth account, and local
  /// cached user data. Returns `null` on success or a localized error message.
  Future<String?> deleteAccount() async {
    final uid = _authGateway.currentUser?.uid ?? _repository.getSavedUid();
    try {
      stopProfileRealtimeSync();
      await _repository.deleteCloudUserData(uid: uid);
      await _authGateway.deleteAccount();
      await _repository.clearAllLocalUserData();
      if (!isClosed) emit(const AuthUnauthenticated());
      return null;
    } on AuthFailureException catch (e) {
      return e.message;
    } catch (_) {
      return 'تعذر حذف الحساب حالياً. حاول مرة أخرى.';
    }
  }

  @override
  Future<void> close() {
    stopProfileRealtimeSync();
    return super.close();
  }
}
