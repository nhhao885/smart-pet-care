// TC-VALID-001 → TC-VALID-030
// Kiểm thử toàn diện AppValidators — không cần Firebase, chạy hoàn toàn offline.
import 'package:flutter_test/flutter_test.dart';
import 'package:smartpetcare/core/utils/validators.dart';

void main() {
  // ─── 1. Email Validation ────────────────────────────────────────────────────
  group('AppValidators.validateEmail', () {
    test('TC-VALID-001: Email hợp lệ (standard) → null', () {
      expect(AppValidators.validateEmail('user@example.com'), isNull);
    });

    test('TC-VALID-002: Email hợp lệ (subdomain) → null', () {
      expect(AppValidators.validateEmail('lan.demo@smartpetcare.vn'), isNull);
    });

    test('TC-VALID-003: Email hợp lệ (gmail) → null', () {
      expect(AppValidators.validateEmail('demo.user@gmail.com'), isNull);
    });

    test('TC-VALID-004: Email null → lỗi', () {
      expect(AppValidators.validateEmail(null), isNotNull);
    });

    test('TC-VALID-005: Email rỗng → lỗi', () {
      expect(AppValidators.validateEmail(''), isNotNull);
    });

    test('TC-VALID-006: Email chỉ khoảng trắng → lỗi', () {
      expect(AppValidators.validateEmail('   '), isNotNull);
    });

    test('TC-VALID-007: Email thiếu @ → lỗi', () {
      expect(AppValidators.validateEmail('invalidemail.com'), isNotNull);
    });

    test('TC-VALID-008: Email thiếu domain → lỗi', () {
      expect(AppValidators.validateEmail('user@'), isNotNull);
    });

    test('TC-VALID-009: Email thiếu tên người dùng → lỗi', () {
      expect(AppValidators.validateEmail('@domain.com'), isNotNull);
    });

    test('TC-VALID-010: Email thiếu extension → lỗi', () {
      expect(AppValidators.validateEmail('user@domain'), isNotNull);
    });
  });

  // ─── 2. Password Validation ─────────────────────────────────────────────────
  group('AppValidators.validatePassword', () {
    test('TC-VALID-011: Mật khẩu đúng 6 ký tự → null', () {
      expect(AppValidators.validatePassword('123456'), isNull);
    });

    test('TC-VALID-012: Mật khẩu > 6 ký tự có đặc biệt → null', () {
      expect(AppValidators.validatePassword('Demo@123'), isNull);
    });

    test('TC-VALID-013: Mật khẩu dài → null', () {
      expect(AppValidators.validatePassword('a' * 20), isNull);
    });

    test('TC-VALID-014: Mật khẩu null → lỗi', () {
      expect(AppValidators.validatePassword(null), isNotNull);
    });

    test('TC-VALID-015: Mật khẩu rỗng → lỗi', () {
      expect(AppValidators.validatePassword(''), isNotNull);
    });

    test('TC-VALID-016: Mật khẩu 5 ký tự (boundary -1) → lỗi', () {
      expect(AppValidators.validatePassword('12345'), isNotNull);
    });

    test('TC-VALID-017: Mật khẩu 1 ký tự → lỗi', () {
      expect(AppValidators.validatePassword('a'), isNotNull);
    });
  });

  // ─── 3. Confirm Password Validation ────────────────────────────────────────
  group('AppValidators.validateConfirmPassword', () {
    test('TC-VALID-018: Confirm khớp → null', () {
      expect(AppValidators.validateConfirmPassword('123456', '123456'), isNull);
    });

    test('TC-VALID-019: Confirm khớp phức tạp → null', () {
      expect(AppValidators.validateConfirmPassword('Demo@123', 'Demo@123'), isNull);
    });

    test('TC-VALID-020: Confirm không khớp → lỗi', () {
      expect(AppValidators.validateConfirmPassword('123456', 'abcdef'), isNotNull);
    });

    test('TC-VALID-021: Confirm rỗng → lỗi', () {
      expect(AppValidators.validateConfirmPassword('', '123456'), isNotNull);
    });

    test('TC-VALID-022: Confirm null → lỗi', () {
      expect(AppValidators.validateConfirmPassword(null, '123456'), isNotNull);
    });

    test('TC-VALID-023: Case sensitive — KHÔNG khớp khi khác case', () {
      // '123ABC' != '123abc'
      expect(AppValidators.validateConfirmPassword('123ABC', '123abc'), isNotNull);
    });
  });

  // ─── 4. Name Validation ─────────────────────────────────────────────────────
  group('AppValidators.validateName', () {
    test('TC-VALID-024: Tên hợp lệ tiếng Anh → null', () {
      expect(AppValidators.validateName('Lucky'), isNull);
    });

    test('TC-VALID-025: Tên hợp lệ tiếng Việt → null', () {
      expect(AppValidators.validateName('Nguyễn Thị Lan'), isNull);
    });

    test('TC-VALID-026: Tên 2 ký tự (boundary) → null', () {
      expect(AppValidators.validateName('An'), isNull);
    });

    test('TC-VALID-027: Tên null → lỗi', () {
      expect(AppValidators.validateName(null), isNotNull);
    });

    test('TC-VALID-028: Tên rỗng → lỗi', () {
      expect(AppValidators.validateName(''), isNotNull);
    });

    test('TC-VALID-029: Tên 1 ký tự (boundary -1) → lỗi', () {
      expect(AppValidators.validateName('A'), isNotNull);
    });

    test('TC-VALID-030: Tên chỉ khoảng trắng → lỗi', () {
      expect(AppValidators.validateName('   '), isNotNull);
    });
  });

  // ─── 5. Positive Number Validation ─────────────────────────────────────────
  group('AppValidators.validatePositiveNumber', () {
    test('TC-VALID-031: Số thập phân dương → null', () {
      expect(AppValidators.validatePositiveNumber('14.2'), isNull);
    });

    test('TC-VALID-032: Số nguyên dương → null', () {
      expect(AppValidators.validatePositiveNumber('100'), isNull);
    });

    test('TC-VALID-033: Số rất nhỏ > 0 → null', () {
      expect(AppValidators.validatePositiveNumber('0.1'), isNull);
    });

    test('TC-VALID-034: Số 0 → lỗi (phải dương tuyệt đối)', () {
      expect(AppValidators.validatePositiveNumber('0'), isNotNull);
    });

    test('TC-VALID-035: Số âm → lỗi', () {
      expect(AppValidators.validatePositiveNumber('-1.5'), isNotNull);
    });

    test('TC-VALID-036: Chuỗi không phải số → lỗi', () {
      expect(AppValidators.validatePositiveNumber('abc'), isNotNull);
    });

    test('TC-VALID-037: Rỗng → lỗi', () {
      expect(AppValidators.validatePositiveNumber(''), isNotNull);
    });

    test('TC-VALID-038: Null → lỗi', () {
      expect(AppValidators.validatePositiveNumber(null), isNotNull);
    });
  });

  // ─── 6. Required Field Validation ──────────────────────────────────────────
  group('AppValidators.validateRequired', () {
    test('TC-VALID-039: Có nội dung → null', () {
      expect(AppValidators.validateRequired('Poodle'), isNull);
    });

    test('TC-VALID-040: Khoảng trắng + nội dung → null', () {
      expect(AppValidators.validateRequired('  Poodle  '), isNull);
    });

    test('TC-VALID-041: Rỗng → lỗi', () {
      expect(AppValidators.validateRequired(''), isNotNull);
    });

    test('TC-VALID-042: Chỉ khoảng trắng → lỗi', () {
      expect(AppValidators.validateRequired('   '), isNotNull);
    });

    test('TC-VALID-043: Null → lỗi', () {
      expect(AppValidators.validateRequired(null), isNotNull);
    });

    test('TC-VALID-044: Custom fieldName xuất hiện trong thông báo', () {
      final error = AppValidators.validateRequired('', 'Tên thú cưng');
      expect(error, contains('Tên thú cưng'));
    });
  });
}
