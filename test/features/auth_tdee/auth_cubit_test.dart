import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nutrivision/core/services/firebase_auth_service.dart';
import 'package:nutrivision/core/services/firestore_sync_service.dart';
import 'package:nutrivision/core/services/local_storage_service.dart';
import 'package:nutrivision/features/auth_tdee/data/repositories/user_profile_repository.dart';
import 'package:nutrivision/features/auth_tdee/domain/entities/user_profile_entity.dart';
import 'package:nutrivision/features/auth_tdee/domain/usecases/calculate_tdee_usecase.dart';
import 'package:nutrivision/features/auth_tdee/presentation/cubit/auth_cubit.dart';

class _MockAuthGateway extends Mock implements AuthGateway {}

class _MockCloudSyncService extends Mock implements CloudSyncService {}

void main() {
  late InMemoryLocalStorageService storage;
  late _MockAuthGateway mockGateway;
  late _MockCloudSyncService mockCloudSync;
  late UserProfileRepository repository;

  final sampleProfile = const CalculateTdeeUseCase()(
    name: 'Amr Ayman',
    email: 'amrayman@gmail.com',
    gender: Gender.male,
    age: 23,
    heightCm: 178,
    weightKg: 75,
    targetWeightKg: 82,
    activityLevel: ActivityLevel.active,
    goal: FitnessGoal.bulking,
    onboardingCompleted: true,
  );

  setUpAll(() {
    registerFallbackValue(sampleProfile);
  });

  setUp(() {
    storage = InMemoryLocalStorageService();
    mockGateway = _MockAuthGateway();
    mockCloudSync = _MockCloudSyncService();
    repository = UserProfileRepository(
      storage: storage,
      cloudSync: mockCloudSync,
    );
    when(() => mockGateway.waitForCurrentUser())
        .thenAnswer((_) async => mockGateway.currentUser);
    when(() => mockCloudSync.watchUserProfile(any()))
        .thenAnswer((_) => const Stream.empty());
    when(() => mockCloudSync.saveUserProfile(any(), any()))
        .thenAnswer((_) async {});
  });

  group('AuthCubit with Firebase AuthGateway & CloudSync', () {
    blocTest<AuthCubit, AuthState>(
      'signInWithGoogle fetches Firestore profile without overwriting remote profile',
      build: () {
        when(() => mockGateway.signInWithGoogle()).thenAnswer(
          (_) async => const AuthSessionUser(
            uid: 'uid_gmail_1',
            email: 'amrayman@gmail.com',
            displayName: 'Amr Ayman',
          ),
        );
        when(() => mockCloudSync.fetchUserProfile('uid_gmail_1'))
            .thenAnswer((_) async => sampleProfile);
        return AuthCubit(repository: repository, authGateway: mockGateway);
      },
      act: (cubit) => cubit.signInWithGoogle(),
      expect: () => [
        const AuthLoading(),
        AuthAuthenticated(sampleProfile, uid: 'uid_gmail_1'),
      ],
      verify: (_) {
        verify(() => mockCloudSync.fetchUserProfile('uid_gmail_1')).called(1);
        verifyNever(() => mockCloudSync.saveUserProfile(any(), any()));
      },
    );

    blocTest<AuthCubit, AuthState>(
      'loginWithEmail emits AuthError with localized Arabic message on AuthFailureException',
      build: () {
        when(() => mockGateway.signInWithEmail(any(), any())).thenThrow(
          const AuthFailureException('البريد الإلكتروني أو كلمة المرور غير صحيحة.'),
        );
        return AuthCubit(repository: repository, authGateway: mockGateway);
      },
      act: (cubit) => cubit.loginWithEmail(
        email: 'amr@nutrivision.app',
        password: 'wrongpassword',
      ),
      expect: () => [
        const AuthLoading(),
        const AuthError('البريد الإلكتروني أو كلمة المرور غير صحيحة.'),
      ],
    );

    blocTest<AuthCubit, AuthState>(
      'logout signs out of AuthGateway and clears session',
      build: () {
        when(() => mockGateway.signOut()).thenAnswer((_) async {});
        return AuthCubit(repository: repository, authGateway: mockGateway);
      },
      act: (cubit) => cubit.logout(),
      expect: () => [const AuthUnauthenticated()],
      verify: (_) {
        verify(() => mockGateway.signOut()).called(1);
      },
    );

    blocTest<AuthCubit, AuthState>(
      'checkSession emits cached AuthAuthenticated immediately without flashing LoginScreen',
      build: () {
        when(() => mockGateway.currentUser).thenReturn(
          const AuthSessionUser(
            uid: 'uid_cached',
            email: 'amr@nutrivision.app',
            displayName: 'Amr',
          ),
        );
        when(() => mockCloudSync.fetchUserProfile('uid_cached'))
            .thenAnswer((_) async => sampleProfile);
        return AuthCubit(repository: repository, authGateway: mockGateway);
      },
      setUp: () async {
        await repository.saveProfile(sampleProfile, uid: 'uid_cached');
      },
      act: (cubit) => cubit.checkSession(),
      expect: () => [
        AuthAuthenticated(sampleProfile, uid: 'uid_cached'),
      ],
    );

    blocTest<AuthCubit, AuthState>(
      'deleteAccount deletes cloud data, deletes auth account, clears storage, and emits AuthUnauthenticated',
      build: () {
        when(() => mockGateway.currentUser).thenReturn(
          const AuthSessionUser(
            uid: 'uid_del',
            email: 'tester@nutrivision.app',
            displayName: 'Tester',
          ),
        );
        when(() => mockCloudSync.deleteAllUserData('uid_del'))
            .thenAnswer((_) async {});
        when(() => mockGateway.deleteAccount()).thenAnswer((_) async {});
        return AuthCubit(repository: repository, authGateway: mockGateway);
      },
      setUp: () async {
        await repository.saveProfile(sampleProfile, uid: 'uid_del');
        await repository.setSession(loggedIn: true, uid: 'uid_del');
        await storage.setString('daily_logs_v1', '{"2026-11-29":{}}');
      },
      act: (cubit) async {
        final err = await cubit.deleteAccount();
        expect(err, isNull);
      },
      expect: () => [const AuthUnauthenticated()],
      verify: (_) {
        verify(() => mockCloudSync.deleteAllUserData('uid_del')).called(1);
        verify(() => mockGateway.deleteAccount()).called(1);
        expect(repository.isLoggedIn(), isFalse);
        expect(repository.getSavedProfile(), isNull);
        expect(storage.getString('daily_logs_v1'), isNull);
      },
    );
  });
}
