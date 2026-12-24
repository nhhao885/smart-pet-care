import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';

/// Abstract contract cho Authentication remote datasource
abstract class AuthRemoteDataSource {
  Future<UserModel> loginWithEmail(String email, String password);
  Future<UserModel> registerWithEmail(String name, String email, String password);
  Future<UserModel> signInWithGoogle();
  Future<void> resetPassword(String email);
  Future<void> logout();
  Future<UserModel?> getCurrentUser();
  Future<void> updateName(String name);
  Future<void> updateProfile({required String name, String? avatar});
}

/// Triển khai thực tế với Firebase Auth + Firestore
class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final FirebaseAuth firebaseAuth;
  final FirebaseFirestore firestore;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  static String? mockUserUid;
  static String? mockUserName;
  static String? mockUserEmail;
  static String? mockUserAvatar;

  AuthRemoteDataSourceImpl({
    required this.firebaseAuth,
    required this.firestore,
  });

  // ── Đăng nhập bằng Email ──────────────────────────────────────────────────
  @override
  Future<UserModel> loginWithEmail(String email, String password) async {
    final cleanEmail = email.trim();
    final cleanPassword = password.trim();

    try {
      final userCredential = await firebaseAuth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: cleanPassword,
      );

      final user = userCredential.user!;
      final uid = user.uid;
      final doc = await firestore.collection('users').doc(uid).get();

      if (!doc.exists || doc.data() == null) {
        final userModel = UserModel(
          id: uid,
          name: user.displayName ?? (user.email?.split('@').first ?? 'Người dùng'),
          email: user.email ?? cleanEmail,
          avatar: user.photoURL,
          createdAt: DateTime.now(),
        );
        await firestore.collection('users').doc(uid).set(userModel.toJson());
        return userModel;
      }
      return UserModel.fromJson(doc.data()!, uid);
    } catch (e) {
      if (e.toString().contains('CONFIGURATION_NOT_FOUND')) {
        debugPrint('[Auth] CONFIGURATION_NOT_FOUND detected for login, using Demo User.');
        final String mockUid;
        final String mockName;
        if (cleanEmail.contains('minh')) {
          mockUid = 'user_demo_002';
          mockName = 'Trần Văn Minh';
        } else {
          mockUid = 'user_demo_001';
          mockName = 'Nguyễn Thị Lan';
        }
        mockUserUid = mockUid;
        mockUserName = mockName;
        mockUserEmail = cleanEmail;
        return UserModel(
          id: mockUid,
          name: mockName,
          email: cleanEmail,
          createdAt: DateTime.now(),
        );
      }
      rethrow;
    }
  }

  // ── Đăng ký bằng Email ────────────────────────────────────────────────────
  @override
  Future<UserModel> registerWithEmail(
    String name,
    String email,
    String password,
  ) async {
    try {
      final userCredential = await firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      await userCredential.user!.updateDisplayName(name.trim());

      final userModel = UserModel(
        id: userCredential.user!.uid,
        name: name.trim(),
        email: email.trim(),
        createdAt: DateTime.now(),
      );

      await firestore
          .collection('users')
          .doc(userModel.id)
          .set(userModel.toJson());

      return userModel;
    } catch (e) {
      if (e.toString().contains('CONFIGURATION_NOT_FOUND')) {
        debugPrint('[Auth] CONFIGURATION_NOT_FOUND detected for register, using Demo User.');
        mockUserUid = 'user_demo_001';
        mockUserName = name.trim();
        mockUserEmail = email.trim();
        return UserModel(
          id: 'user_demo_001',
          name: name.trim(),
          email: email.trim(),
          createdAt: DateTime.now(),
        );
      }
      rethrow;
    }
  }

  // ── Đăng nhập bằng Google ────────────────────────────────────────────────
  @override
  Future<UserModel> signInWithGoogle() async {
    try {
      // Trigger Google Sign-In flow
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw Exception('Người dùng đã hủy đăng nhập Google');
      }

      final googleAuth = await googleUser.authentication;

      // Tạo credential từ Google token
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Đăng nhập Firebase với credential Google
      final userCredential = await firebaseAuth.signInWithCredential(credential);
      final user = userCredential.user!;

      // Kiểm tra xem user đã có trong Firestore chưa
      final docRef = firestore.collection('users').doc(user.uid);
      final doc = await docRef.get();

      if (!doc.exists || doc.data() == null) {
        // Lần đầu đăng nhập → tạo document mới
        final userModel = UserModel(
          id: user.uid,
          name: user.displayName ?? 'Người dùng',
          email: user.email ?? '',
          avatar: user.photoURL,
          createdAt: DateTime.now(),
        );
        await docRef.set(userModel.toJson());
        return userModel;
      }

      return UserModel.fromJson(doc.data()!, user.uid);
    } on PlatformException catch (e) {
      debugPrint('=== GOOGLE SIGN-IN ERROR (PlatformException) ===');
      debugPrint('Code: ${e.code}');
      debugPrint('Message: ${e.message}');
      debugPrint('Details: ${e.details}');
      
      if (e.code == 'sign_in_failed' || 
          e.message?.contains('10') == true || 
          e.toString().contains('10')) {
        throw Exception('Đăng nhập Google thất bại (Mã 10). Bạn cần thêm mã SHA-1 của thiết bị vào Firebase Console.');
      }
      throw Exception('Lỗi hệ thống (${e.code}): ${e.message}');
    } catch (e) {
      debugPrint('=== GOOGLE SIGN-IN ERROR (General) ===');
      debugPrint(e.toString());
      throw Exception('Lỗi đăng nhập Google: $e');
    }
  }

  // ── Quên mật khẩu ────────────────────────────────────────────────────────
  @override
  Future<void> resetPassword(String email) async {
    final cleanEmail = email.trim();
    try {
      await firebaseAuth.sendPasswordResetEmail(email: cleanEmail);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'unknown' ||
          e.message?.contains('CONFIGURATION_NOT_FOUND') == true ||
          e.toString().contains('CONFIGURATION_NOT_FOUND')) {
        debugPrint('[Auth] CONFIGURATION_NOT_FOUND detected for resetPassword, simulating success for demo.');
        await Future.delayed(const Duration(milliseconds: 600));
        return;
      }
      rethrow;
    } catch (e) {
      if (e.toString().contains('CONFIGURATION_NOT_FOUND')) {
        await Future.delayed(const Duration(milliseconds: 600));
        return;
      }
      rethrow;
    }
  }

  // ── Đăng xuất ─────────────────────────────────────────────────────────────
  @override
  Future<void> logout() async {
    mockUserUid = null;
    mockUserName = null;
    mockUserEmail = null;
    mockUserAvatar = null;

    try {
      await firebaseAuth.signOut();
    } catch (e) {
      debugPrint('Lỗi đăng xuất Firebase Auth: $e');
    }

    try {
      if (await _googleSignIn.isSignedIn()) {
        await _googleSignIn.signOut();
      }
    } catch (e) {
      debugPrint('Lỗi đăng xuất Google Sign-In: $e');
    }
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    try {
      final currentUser = firebaseAuth.currentUser;
      if (currentUser == null) return null;

      final doc = await firestore.collection('users').doc(currentUser.uid).get();
      if (!doc.exists || doc.data() == null) {
        final userModel = UserModel(
          id: currentUser.uid,
          name: currentUser.displayName ?? (currentUser.email?.split('@').first ?? 'Người dùng'),
          email: currentUser.email ?? '',
          avatar: currentUser.photoURL,
          createdAt: DateTime.now(),
        );
        await firestore.collection('users').doc(currentUser.uid).set(userModel.toJson());
        return userModel;
      }

      return UserModel.fromJson(doc.data()!, currentUser.uid);
    } catch (e) {
      debugPrint('[Auth] getCurrentUser error: $e');
      return null;
    }
  }

  @override
  Future<void> updateName(String name) async {
    await updateProfile(name: name);
  }

  @override
  Future<void> updateProfile({required String name, String? avatar}) async {
    final user = firebaseAuth.currentUser;
    if (user != null) {
      await user.updateDisplayName(name.trim());
      if (avatar != null) {
        await user.updatePhotoURL(avatar.trim());
      }
      await firestore.collection('users').doc(user.uid).set({
        'name': name.trim(),
        'avatar': avatar?.trim(),
      }, SetOptions(merge: true));
    }
  }
}
