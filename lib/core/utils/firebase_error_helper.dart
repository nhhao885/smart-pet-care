/// Chuyển đổi mã lỗi Firebase Auth sang thông báo tiếng Việt thân thiện
String translateFirebaseAuthError(String errorMessage) {
  var cleanMsg = errorMessage;
  if (cleanMsg.contains('[ServerFailure]:')) {
    cleanMsg = cleanMsg.replaceAll('[ServerFailure]:', '');
  }
  if (cleanMsg.contains('Exception:')) {
    cleanMsg = cleanMsg.replaceAll('Exception:', '');
  }
  cleanMsg = cleanMsg.trim();

  final lower = cleanMsg.toLowerCase();

  if (lower.contains('user-not-found') ||
      lower.contains('no user record') ||
      lower.contains('invalid-credential') ||
      lower.contains('wrong-password') ||
      lower.contains('invalid_login_credentials')) {
    return 'Email hoặc mật khẩu không đúng. Vui lòng kiểm tra lại.';
  }
  if (lower.contains('email-already-in-use')) {
    return 'Email này đã được sử dụng. Vui lòng dùng email khác.';
  }
  if (lower.contains('invalid-email')) {
    return 'Địa chỉ email không hợp lệ.';
  }
  if (lower.contains('weak-password')) {
    return 'Mật khẩu quá yếu. Vui lòng dùng ít nhất 6 ký tự.';
  }
  if (lower.contains('too-many-requests')) {
    return 'Quá nhiều lần thử đăng nhập. Vui lòng đợi một lúc rồi thử lại.';
  }
  if (lower.contains('network-request-failed') ||
      lower.contains('network')) {
    return 'Lỗi kết nối mạng. Vui lòng kiểm tra internet.';
  }
  if (lower.contains('user-disabled')) {
    return 'Tài khoản này đã bị vô hiệu hóa.';
  }
  if (lower.contains('operation-not-allowed')) {
    return 'Phương thức đăng nhập này chưa được kích hoạt.';
  }
  if (lower.contains('không tìm thấy dữ liệu người dùng')) {
    return 'Không tìm thấy thông tin tài khoản.';
  }
  if (lower.contains('configuration_not_found')) {
    return 'Dịch vụ Reset Email chưa được cấu hình trên Firebase Console. Vui lòng thử lại sau.';
  }

  return cleanMsg.isNotEmpty ? cleanMsg : 'Đã xảy ra lỗi. Vui lòng thử lại sau.';
}

/// Validate email
String? validateEmail(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Vui lòng nhập email.';
  }
  final emailRegex = RegExp(r'^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$');
  if (!emailRegex.hasMatch(value.trim())) {
    return 'Địa chỉ email không hợp lệ.';
  }
  return null;
}

/// Validate password
String? validatePassword(String? value) {
  if (value == null || value.isEmpty) {
    return 'Vui lòng nhập mật khẩu.';
  }
  if (value.length < 6) {
    return 'Mật khẩu phải có ít nhất 6 ký tự.';
  }
  return null;
}

/// Validate name
String? validateName(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Vui lòng nhập họ và tên.';
  }
  if (value.trim().length < 2) {
    return 'Tên phải có ít nhất 2 ký tự.';
  }
  return null;
}
