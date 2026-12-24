// TC-VAC-STATUS-001 → TC-VAC-STATUS-012
// Kiểm thử VaccineModel.calcStatus() — boundary values, không cần Firebase.
import 'package:flutter_test/flutter_test.dart';
import 'package:smartpetcare/features/vaccine/data/models/vaccine_model.dart';

void main() {
  group('VaccineModel.calcStatus — Tính trạng thái tiêm phòng', () {
    final now = DateTime.now();

    // ── Null nextDate ────────────────────────────────────────────────────────
    test('TC-VAC-STATUS-001: nextDate = null → "Đã tiêm"', () {
      expect(VaccineModel.calcStatus(null), equals('Đã tiêm'));
    });

    // ── Quá hạn (past dates) ─────────────────────────────────────────────────
    test('TC-VAC-STATUS-002: nextDate = hôm qua → "Quá hạn"', () {
      expect(
        VaccineModel.calcStatus(now.subtract(const Duration(days: 1))),
        equals('Quá hạn'),
      );
    });

    test('TC-VAC-STATUS-003: nextDate = 30 ngày trước → "Quá hạn"', () {
      expect(
        VaccineModel.calcStatus(now.subtract(const Duration(days: 30))),
        equals('Quá hạn'),
      );
    });

    test('TC-VAC-STATUS-004: nextDate = 365 ngày trước → "Quá hạn"', () {
      expect(
        VaccineModel.calcStatus(now.subtract(const Duration(days: 365))),
        equals('Quá hạn'),
      );
    });

    // ── Sắp tiêm (0–30 days future) ──────────────────────────────────────────
    test('TC-VAC-STATUS-005: nextDate = 1 ngày tới → "Sắp tiêm"', () {
      expect(
        VaccineModel.calcStatus(now.add(const Duration(days: 1))),
        equals('Sắp tiêm'),
      );
    });

    test('TC-VAC-STATUS-006: nextDate = 5 ngày tới → "Sắp tiêm" (Bông scenario)', () {
      expect(
        VaccineModel.calcStatus(now.add(const Duration(days: 5))),
        equals('Sắp tiêm'),
      );
    });

    test('TC-VAC-STATUS-007: nextDate = 20 ngày tới → "Sắp tiêm" (Mochi scenario)', () {
      expect(
        VaccineModel.calcStatus(now.add(const Duration(days: 20))),
        equals('Sắp tiêm'),
      );
    });

    test('TC-VAC-STATUS-008: nextDate = đúng 30 ngày tới (boundary) → "Sắp tiêm"', () {
      expect(
        VaccineModel.calcStatus(now.add(const Duration(days: 30))),
        equals('Sắp tiêm'),
      );
    });

    // ── Đã tiêm (> 30 days future) ───────────────────────────────────────────
    test('TC-VAC-STATUS-009: nextDate = 32 ngày tới (boundary+2) → "Đã tiêm"', () {
      expect(
        VaccineModel.calcStatus(now.add(const Duration(days: 32))),
        equals('Đã tiêm'),
      );
    });

    test('TC-VAC-STATUS-010: nextDate = 65 ngày tới → "Đã tiêm" (Lucky vaccine dại)', () {
      expect(
        VaccineModel.calcStatus(now.add(const Duration(days: 65))),
        equals('Đã tiêm'),
      );
    });

    test('TC-VAC-STATUS-011: nextDate = 185 ngày tới → "Đã tiêm"', () {
      expect(
        VaccineModel.calcStatus(now.add(const Duration(days: 185))),
        equals('Đã tiêm'),
      );
    });

    test('TC-VAC-STATUS-012: nextDate = 1 năm tới → "Đã tiêm"', () {
      expect(
        VaccineModel.calcStatus(now.add(const Duration(days: 365))),
        equals('Đã tiêm'),
      );
    });

    // ── Output chỉ là 3 giá trị hợp lệ ─────────────────────────────────────
    test('TC-VAC-STATUS-013: Output luôn nằm trong tập {Đã tiêm, Sắp tiêm, Quá hạn}', () {
      final validStatuses = {'Đã tiêm', 'Sắp tiêm', 'Quá hạn'};
      final testDates = [
        null,
        now.subtract(const Duration(days: 100)),
        now.subtract(const Duration(days: 1)),
        now.add(const Duration(days: 1)),
        now.add(const Duration(days: 30)),
        now.add(const Duration(days: 32)),
        now.add(const Duration(days: 200)),
      ];
      for (final d in testDates) {
        expect(validStatuses.contains(VaccineModel.calcStatus(d)), isTrue,
            reason: 'Ngày $d sinh ra status không hợp lệ');
      }
    });
  });
}
