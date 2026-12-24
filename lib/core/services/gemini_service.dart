import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartpetcare/features/ai_recommendation/domain/pet_ai_engine.dart';

class GeminiService {
  static const String _apiKeyKey = 'gemini_api_key';

  static Future<String?> getApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_apiKeyKey);
  }

  static Future<void> saveApiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiKeyKey, key.trim());
  }

  static Future<void> deleteApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_apiKeyKey);
  }

  static Future<List<AiSuggestion>> getRecommendations({
    required String apiKey,
    required String species,
    required String breed,
    required double weight,
    required DateTime birthDate,
    required List vaccines,
    required List recentHealthLogs,
    required List upcomingReminders,
    required List weightLogs,
  }) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final url = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent');

      final vaccinesSummary = vaccines.map((v) => '${v.name} (${v.status}, tiếp theo: ${v.nextDate})').join(', ');
      final healthLogsSummary = recentHealthLogs.map((l) => '${l.date.toString().split(' ').first}: ${l.status} (${l.note})').join(', ');
      final remindersSummary = upcomingReminders.map((r) => '${r.title} (${r.dateTime})').join(', ');
      final weightLogsSummary = weightLogs.map((w) => '${w.date.toString().split(' ').first}: ${w.weight}kg').join(', ');

      final prompt = '''
Bạn là một chuyên gia thú y và trợ lý AI chăm sóc thú cưng chuyên nghiệp.
Hãy phân tích dữ liệu thực tế của thú cưng sau đây và đưa ra từ 3 đến 5 lời khuyên hữu ích, thực tế về dinh dưỡng, sức khỏe, tiêm phòng hoặc chăm sóc.

Thông tin thú cưng:
- Loài: $species
- Giống: $breed
- Cân nặng: $weight kg
- Ngày sinh: ${birthDate.toIso8601String()}
- Lịch sử tiêm phòng: $vaccinesSummary
- Nhật ký sức khỏe gần đây: $healthLogsSummary
- Nhắc nhở sắp tới: $remindersSummary
- Lịch sử cân nặng: $weightLogsSummary

Hãy trả về kết quả dưới dạng một JSON Array duy nhất chứa các JSON Object. Tuyệt đối KHÔNG trả về bất kỳ văn bản giải thích nào khác ngoài JSON, không bọc trong thẻ markdown ```json hay ```. Các thuộc tính của mỗi object bắt buộc phải như sau:
- category: Thể loại lời khuyên (chọn một trong các từ sau: 'Dinh dưỡng', 'Sức khỏe', 'Vaccine', 'Chăm sóc')
- priority: Mức độ ưu tiên ('Cao', 'Trung bình', 'Thấp')
- icon: Emoji tương ứng (ví dụ: '🍼', '⚖️', '⚠️', '🛁', '🪮', '💉')
- title: Tiêu đề ngắn gọn của lời khuyên bằng tiếng Việt
- description: Nội dung chi tiết của lời khuyên bằng tiếng Việt, viết cụ thể theo thông tin của thú cưng này (khoảng 2-3 câu)
- color: Mã màu HEX tương ứng với mức độ ưu tiên dưới dạng số nguyên (để hiển thị trực quan, ví dụ: 4294932085 cho Cao/Đỏ [0xFFFF7675], 4294942531 cho Trung bình/Cam [0xFFFF9F43], 4285848063 cho Thấp/Xanh dương [0xFF74B9FF])
''';

      final request = await client.postUrl(url);
      request.headers.contentType = ContentType.json;
      request.headers.set('x-goog-api-key', apiKey);
      
      final body = {
        'contents': [
          {
            'parts': [
              {'text': prompt}
            ]
          }
        ]
      };
      
      request.write(jsonEncode(body));
      final response = await request.close().timeout(const Duration(seconds: 25));
      
      if (response.statusCode != 200) {
        throw Exception('API Gemini trả về mã lỗi: ${response.statusCode}');
      }
      
      final responseBody = await response.transform(utf8.decoder).join();
      final jsonResponse = jsonDecode(responseBody) as Map<String, dynamic>;
      final candidates = jsonResponse['candidates'] as List?;
      if (candidates == null || candidates.isEmpty) {
        throw Exception('API Gemini không trả về gợi ý nào.');
      }

      final text = candidates.first['content']['parts'][0]['text'] as String;
      
      // Clean text if Gemini wraps it in ```json ... ```
      String cleanedText = text.trim();
      if (cleanedText.startsWith('```')) {
        cleanedText = cleanedText.replaceAll(RegExp(r'^```json\s*'), '');
        cleanedText = cleanedText.replaceAll(RegExp(r'^```\s*'), '');
        cleanedText = cleanedText.replaceAll(RegExp(r'\s*```$'), '');
      }
      cleanedText = cleanedText.trim();
      
      final List decoded = jsonDecode(cleanedText);
      return decoded.map((e) => AiSuggestion(
        category: e['category'] ?? 'Chăm sóc',
        priority: e['priority'] ?? 'Trung bình',
        icon: e['icon'] ?? '🐾',
        title: e['title'] ?? 'Gợi ý từ AI',
        description: e['description'] ?? '',
        color: e['color'] is int ? e['color'] : int.tryParse(e['color'].toString()) ?? 0xFF74B9FF,
      )).toList();
    } finally {
      client.close();
    }
  }
}
