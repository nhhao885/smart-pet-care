class NotificationService {
  static Future<void> init() async {}
  
  static Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime dateTime,
  }) async {}

  static Future<void> cancel(int id) async {}
}
