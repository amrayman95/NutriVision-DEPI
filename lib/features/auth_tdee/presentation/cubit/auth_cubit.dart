import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
  const AuthAuthenticated(this.profile);

  final UserProfileEntity profile;

  @override
  List<Object?> get props => [profile];
}

class AuthError extends AuthState {
  const AuthError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit({required UserProfileRepository repository})
      : this._(repository: repository);

  AuthCubit._({required this._repository}) : super(const AuthInitial());

  final UserProfileRepository _repository;

  void checkSession() {
    if (_repository.isLoggedIn()) {
      final profile =
          _repository.getSavedProfile() ?? _repository.createDefaultProfile();
      emit(AuthAuthenticated(profile));
    } else {
      emit(const AuthUnauthenticated());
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
    await Future<void>.delayed(const Duration(milliseconds: 350));

    final existing = _repository.getSavedProfile();
    final profile = (existing ??
            _repository.createDefaultProfile(
              name: email.split('@').first,
              email: email.trim(),
            ))
        .copyWith(email: email.trim());

    await _repository.saveProfile(profile);
    await _repository.setLoggedIn(true);
    emit(AuthAuthenticated(profile));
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
    await Future<void>.delayed(const Duration(milliseconds: 350));

    final profile = _repository.createDefaultProfile(
      name: name.trim(),
      email: email.trim(),
    );
    await _repository.saveProfile(profile);
    await _repository.setLoggedIn(true);
    emit(AuthAuthenticated(profile));
  }

  Future<void> signInWithGoogle() async {
    emit(const AuthLoading());
    await Future<void>.delayed(const Duration(milliseconds: 350));

    final existing = _repository.getSavedProfile();
    final profile = existing ??
        _repository.createDefaultProfile(
          name: 'عمرو أيمن',
          email: 'amrayman@gmail.com',
        );
    await _repository.saveProfile(profile);
    await _repository.setLoggedIn(true);
    emit(AuthAuthenticated(profile));
  }

  Future<void> updateSessionProfile(UserProfileEntity profile) async {
    await _repository.saveProfile(profile);
    emit(AuthAuthenticated(profile));
  }

  Future<void> logout() async {
    await _repository.logout();
    emit(const AuthUnauthenticated());
  }
}
