// TC-ERR-001 → TC-ERR-016
// Kiểm thử translateFirebaseAuthError() — không cần Firebase.
import 'package:flutter_test/flutter_test.dart';
import 'package:smartpetcare/core/utils/firebase_error_helper.dart';

void main() {
  group('translateFirebaseAuthError — Dịch lỗi Firebase sang tiếng Việt', () {
    // ── Authentication Errors ────────────────────────────────────────────────
    test('TC-ERR-001: user-not-found → chứa "Email hoặc mật khẩu"', () {
      expect(
        translateFirebaseAuthError('[firebase_auth/user-not-found]'),
        contains('Email hoặc mật khẩu'),
      );
    });

    test('TC-ERR-002: wrong-password → chứa "Email hoặc mật khẩu"', () {
      expect(
        translateFirebaseAuthError('[firebase_auth/wrong-password]'),
        contains('Email hoặc mật khẩu'),
      );
    });

    test('TC-ERR-003: invalid-credential → chứa "Email hoặc mật khẩu"', () {
      expect(
        translateFirebaseAuthError('[firebase_auth/invalid-credential]'),
        contains('Email hoặc mật khẩu'),
      );
    });

    test('TC-ERR-004: invalid_login_credentials → chứa "Email hoặc mật khẩu"', () {
      expect(
        translateFirebaseAuthError('[firebase_auth/invalid_login_credentials]'),
        contains('Email hoặc mật khẩu'),
      );
    });

    // ── Registration Errors ──────────────────────────────────────────────────
    test('TC-ERR-005: email-already-in-use → chứa "đã được sử dụng"', () {
      expect(
        translateFirebaseAuthError('[firebase_auth/email-already-in-use]'),
        contains('đã được sử dụng'),
      );
    });

    test('TC-ERR-006: weak-password → chứa "quá yếu"', () {
      expect(
        translateFirebaseAuthError('[firebase_auth/weak-password]'),
        contains('quá yếu'),
      );
    });

    test('TC-ERR-007: invalid-email → chứa "không hợp lệ"', () {
      expect(
        translateFirebaseAuthError('[firebase_auth/invalid-email]'),
        contains('không hợp lệ'),
      );
    });

    // ── Network Errors ───────────────────────────────────────────────────────
    test('TC-ERR-008: network-request-failed → chứa "mạng"', () {
      expect(
        translateFirebaseAuthError('[firebase_auth/network-request-failed]'),
        contains('mạng'),
      );
    });

    // ── Account Status Errors ────────────────────────────────────────────────
    test('TC-ERR-009: user-disabled → chứa "vô hiệu hóa"', () {
      expect(
        translateFirebaseAuthError('[firebase_auth/user-disabled]'),
        contains('vô hiệu hóa'),
      );
    });

    test('TC-ERR-010: too-many-requests → chứa "nhiều lần"', () {
      expect(
        translateFirebaseAuthError('[firebase_auth/too-many-requests]'),
        contains('nhiều lần'),
      );
    });

    test('TC-ERR-011: operation-not-allowed → chứa "chưa được kích hoạt"', () {
      expect(
        translateFirebaseAuthError('[firebase_auth/operation-not-allowed]'),
        contains('chưa được kích hoạt'),
      );
    });

    // ── Config Errors ────────────────────────────────────────────────────────
    test('TC-ERR-012: configuration_not_found → chứa "Reset Email"', () {
      expect(
        translateFirebaseAuthError('[firebase_auth/configuration_not_found]'),
        contains('Reset Email'),
      );
    });

    // ── Edge Cases ───────────────────────────────────────────────────────────
    test('TC-ERR-013: Chuỗi rỗng → fallback không rỗng', () {
      expect(translateFirebaseAuthError(''), isNotEmpty);
    });

    test('TC-ERR-014: Lỗi không xác định → trả về message gốc hoặc fallback', () {
      final msg = translateFirebaseAuthError('some-unknown-error-xyz');
      expect(msg, isNotEmpty);
    });

    test('TC-ERR-015: Prefix [ServerFailure]: bị loại bỏ trước khi dịch', () {
      expect(
        translateFirebaseAuthError(
            '[ServerFailure]: [firebase_auth/user-not-found]'),
        contains('Email hoặc mật khẩu'),
      );
    });

    test('TC-ERR-016: Prefix Exception: bị loại bỏ trước khi dịch', () {
      expect(
        translateFirebaseAuthError(
            'Exception: [firebase_auth/email-already-in-use]'),
        contains('đã được sử dụng'),
      );
    });
  });
}
