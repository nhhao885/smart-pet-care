/// Các hàm validation dùng chung toàn ứng dụng
class AppValidators {
  AppValidators._();

  /// Validate email
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Vui lòng nhập email.';
    }
    final emailRegex = RegExp(r'^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Email không đúng định dạng.';
    }
    return null;
  }

  /// Validate password (tối thiểu 6 ký tự)
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Vui lòng nhập mật khẩu.';
    }
    if (value.length < 6) {
      return 'Mật khẩu phải có ít nhất 6 ký tự.';
    }
    return null;
  }

  /// Validate confirm password
  static String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Vui lòng xác nhận mật khẩu.';
    }
    if (value != password) {
      return 'Mật khẩu xác nhận không khớp.';
    }
    return null;
  }

  /// Validate tên (không để trống)
  static String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Vui lòng nhập họ tên.';
    }
    if (value.trim().length < 2) {
      return 'Tên phải có ít nhất 2 ký tự.';
    }
    return null;
  }

  /// Validate required field chung
  static String? validateRequired(String? value, [String? fieldName]) {
    if (value == null || value.trim().isEmpty) {
      return 'Vui lòng nhập ${fieldName ?? 'thông tin'}.';
    }
    return null;
  }

  /// Validate số dương (cân nặng...)
  static String? validatePositiveNumber(String? value, [String? fieldName]) {
    if (value == null || value.trim().isEmpty) {
      return 'Vui lòng nhập ${fieldName ?? 'giá trị'}.';
    }
    final num = double.tryParse(value.trim());
    if (num == null || num <= 0) {
      return '${fieldName ?? 'Giá trị'} phải là số dương.';
    }
    return null;
  }
}
