import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/user_entity.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';

// ── Infrastructure providers ───────────────────────────────────────────────

final firebaseAuthProvider = Provider<FirebaseAuth>(
  (ref) => FirebaseAuth.instance,
);

final firestoreProvider = Provider<FirebaseFirestore>(
  (ref) => FirebaseFirestore.instance,
);

// ── Data / Repository providers ───────────────────────────────────────────

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSourceImpl(
    firebaseAuth: ref.watch(firebaseAuthProvider),
    firestore: ref.watch(firestoreProvider),
  );
});

final authRepositoryProvider = Provider<AuthRepositoryImpl>((ref) {
  return AuthRepositoryImpl(ref.watch(authRemoteDataSourceProvider));
});

// ── Auth state stream provider ─────────────────────────────────────────────
/// Stream theo dõi trạng thái đăng nhập Firebase (dùng cho routing)
final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(firebaseAuthProvider).authStateChanges();
});

// ── AuthController ─────────────────────────────────────────────────────────

class AuthController extends AsyncNotifier<UserEntity?> {
  AuthRepositoryImpl get _repository => ref.read(authRepositoryProvider);

  @override
  FutureOr<UserEntity?> build() async {
    try {
      final fbUser = ref.read(firebaseAuthProvider).currentUser;
      if (fbUser != null) {
        try {
          final doc = await ref.read(firestoreProvider).collection('users').doc(fbUser.uid).get();
          if (doc.exists && doc.data() != null) {
            return UserEntity(
              id: fbUser.uid,
              name: doc.data()?['name'] ?? '',
              email: fbUser.email ?? '',
              avatar: doc.data()?['avatar'],
              createdAt: (doc.data()?['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
            );
          }
        } catch (_) {
          return UserEntity(
            id: fbUser.uid,
            name: fbUser.displayName ?? fbUser.email?.split('@').first ?? 'Người dùng',
            email: fbUser.email ?? '',
            createdAt: DateTime.now(),
          );
        }
      }
    } catch (e) {
      try {
        await ref.read(firebaseAuthProvider).signOut();
      } catch (_) {}
      return null;
    }
    return null;
  }

  /// Đăng nhập bằng email + password
  Future<void> login(String email, String password) async {
    state = const AsyncValue.loading();
    try {
      final result = await _repository.loginWithEmail(email, password);
      state = result.fold(
        (failure) => AsyncValue.error(failure.message, StackTrace.current),
        (user) => AsyncValue.data(user),
      );
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Đăng ký tài khoản mới
  Future<void> register(String name, String email, String password) async {
    state = const AsyncValue.loading();
    try {
      final result = await _repository.registerWithEmail(name, email, password);
      state = result.fold(
        (failure) => AsyncValue.error(failure.message, StackTrace.current),
        (user) => AsyncValue.data(user),
      );
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Đăng nhập bằng Google
  Future<void> loginWithGoogle() async {
    state = const AsyncValue.loading();
    try {
      final result = await _repository.signInWithGoogle();
      state = result.fold(
        (failure) => AsyncValue.error(failure.message, StackTrace.current),
        (user) => AsyncValue.data(user),
      );
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Gửi email đặt lại mật khẩu
  /// Trả về null nếu thành công, message lỗi nếu thất bại
  Future<String?> resetPassword(String email) async {
    final result = await _repository.resetPassword(email);
    return result.fold(
      (failure) => failure.message,
      (_) => null,
    );
  }

  /// Đăng xuất
  Future<void> logout() async {
    state = const AsyncValue.loading();
    final result = await _repository.logout();
    state = result.fold(
      (failure) => AsyncValue.error(failure.message, StackTrace.current),
      (_) => const AsyncValue.data(null),
    );
  }

  /// Cập nhật tên người dùng
  Future<String?> updateName(String name) async {
    return updateProfile(name: name, avatar: state.value?.avatar);
  }

  /// Cập nhật tên và avatar người dùng
  Future<String?> updateProfile({required String name, String? avatar}) async {
    final result = await _repository.updateProfile(name: name, avatar: avatar);
    return result.fold(
      (failure) => failure.message,
      (_) async {
        // Cập nhật lại state cục bộ của controller
        final current = state.value;
        if (current != null) {
          state = AsyncValue.data(
            UserEntity(
              id: current.id,
              name: name.trim(),
              email: current.email,
              avatar: avatar?.trim().isEmpty == true ? null : avatar?.trim(),
              createdAt: current.createdAt,
            ),
          );
        }
        return null;
      },
    );
  }
}

// ── Provider khai báo ──────────────────────────────────────────────────────

final authControllerProvider =
    AsyncNotifierProvider<AuthController, UserEntity?>(() {
      return AuthController();
    });
