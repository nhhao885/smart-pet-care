// AI Engine - no external domain imports needed

/// Rule-Based AI Engine cho tư vấn sức khỏe thú cưng
/// Không cần model AI phức tạp — sử dụng các quy tắc y khoa cơ bản
class PetAiEngine {
  PetAiEngine._();

  /// Sinh danh sách gợi ý dựa trên thông tin thú cưng và lịch sử
  static List<AiSuggestion> generateSuggestions({
    required String species,
    required String breed,
    required double weight,
    required DateTime birthDate,
    required List vaccines,
    required List recentHealthLogs,
    required List upcomingReminders,
    required List weightLogs,
    List? activityLogs,
  }) {
    final suggestions = <AiSuggestion>[];
    final now = DateTime.now();
    final ageMonths = (now.year - birthDate.year) * 12 + (now.month - birthDate.month);

    // ── Quy tắc tuổi ──────────────────────────────────────────────────────
    if (ageMonths < 6) {
      suggestions.add(AiSuggestion(
        category: 'Dinh dưỡng',
        priority: 'Cao',
        icon: '🍼',
        title: 'Thú cưng còn nhỏ',
        description: 'Giai đoạn dưới 6 tháng cần cho ăn 3-4 bữa/ngày với thức ăn dành cho thú non. '
            'Đảm bảo đủ protein và canxi để phát triển xương.',
        color: 0xFFFF9F43,
      ));
    }

    if (ageMonths >= 84) { // 7 tuổi+
      suggestions.add(AiSuggestion(
        category: 'Sức khỏe',
        priority: 'Cao',
        icon: '👴',
        title: 'Thú cưng lớn tuổi',
        description: 'Thú cưng từ 7 tuổi trở lên cần khám sức khỏe tổng quát 6 tháng/lần. '
            'Chú ý dấu hiệu viêm khớp, vấn đề thận và răng miệng.',
        color: 0xFF74B9FF,
      ));
    }

    // ── Quy tắc cân nặng ──────────────────────────────────────────────────
    final weightRanges = _getWeightRange(species, breed, ageMonths);
    if (weightRanges != null) {
      if (weight < weightRanges.min) {
        suggestions.add(AiSuggestion(
          category: 'Dinh dưỡng',
          priority: 'Trung bình',
          icon: '⚖️',
          title: 'Cân nặng dưới mức',
          description: 'Cân nặng hiện tại ($weight kg) thấp hơn mức bình thường (${weightRanges.min}-${weightRanges.max}kg) cho $breed. '
              'Tăng khẩu phần ăn và bổ sung chất béo lành mạnh.',
          color: 0xFFFF7675,
        ));
      } else if (weight > weightRanges.max) {
        suggestions.add(AiSuggestion(
          category: 'Dinh dưỡng',
          priority: 'Trung bình',
          icon: '⚠️',
          title: 'Cân nặng vượt mức',
          description: 'Cân nặng hiện tại ($weight kg) cao hơn mức bình thường (${weightRanges.min}-${weightRanges.max}kg) cho $breed. '
              'Giảm khẩu phần ăn và tăng cường vận động.',
          color: 0xFFFFD89B,
        ));
      }
    }

    // ── Quy tắc AI Bổ sung 1: Cân nặng tăng > 15% so với tháng trước ───────
    if (weightLogs.length >= 2) {
      final latest = weightLogs[0];
      final monthAgoLogs = weightLogs.where((l) => latest.date.difference(l.date).inDays <= 30 && latest.date.difference(l.date).inDays > 0).toList();
      if (monthAgoLogs.isNotEmpty) {
        final oldestInMonth = monthAgoLogs.last;
        if (oldestInMonth.weight > 0) {
          final pctDiff = ((latest.weight - oldestInMonth.weight) / oldestInMonth.weight) * 100;
          if (pctDiff > 15) {
            suggestions.add(AiSuggestion(
              category: 'Dinh dưỡng',
              priority: 'Cao',
              icon: '⚖️',
              title: 'Cân nặng tăng bất thường',
              description: 'Cân nặng của thú cưng tăng ${pctDiff.toStringAsFixed(1)}% so với tháng trước. Vui lòng xem lại chế độ ăn.',
              color: 0xFFFF7675,
            ));
          }
        }
      }
    }

    // ── Quy tắc vaccine ───────────────────────────────────────────────────
    final overdueVaccines = vaccines.where((v) => v.status == 'Quá hạn').toList();
    if (overdueVaccines.isNotEmpty) {
      suggestions.add(AiSuggestion(
        category: 'Vaccine',
        priority: 'Cao',
        icon: '💉',
        title: '${overdueVaccines.length} vaccine quá hạn',
        description: 'Các vaccine sau đã quá hạn: ${overdueVaccines.map((v) => v.name).join(', ')}. '
            'Hãy đặt lịch tiêm ngay để bảo vệ sức khỏe thú cưng.',
        color: 0xFFFF7675,
      ));
    }

    if (vaccines.isEmpty && ageMonths >= 2) {
      suggestions.add(AiSuggestion(
        category: 'Vaccine',
        priority: 'Cao',
        icon: '💉',
        title: 'Chưa có lịch tiêm vaccine',
        description: species == 'Chó'
            ? 'Chó cần tiêm vaccine 5 bệnh lúc 6-8 tuần tuổi, sau đó mỗi năm nhắc lại. Vaccine dại bắt buộc từ 3 tháng tuổi.'
            : 'Mèo cần tiêm vaccine cúm mèo và FPV lúc 8-9 tuần tuổi. Vaccine dại từ 3 tháng tuổi.',
        color: 0xFFFF7675,
      ));
    }

    // ── Quy tắc sức khỏe ─────────────────────────────────────────────────
    if (recentHealthLogs.isNotEmpty) {
      final badLogs = recentHealthLogs.where((l) => 
        l.status.toLowerCase() == 'kém' || 
        l.status.toLowerCase() == 'sick' || 
        l.status.toLowerCase() == 'ốm'
      ).length;
      if (badLogs >= 2) {
        suggestions.add(AiSuggestion(
          category: 'Khẩn cấp',
          priority: 'Cao',
          icon: '🚨',
          title: 'Sức khỏe kém liên tục',
          description: 'Phát hiện $badLogs lần ghi nhận tình trạng kém trong gần đây. '
              'Hãy đưa thú cưng đến khám bác sĩ thú y ngay.',
          color: 0xFFFF7675,
        ));
      }
    }

    // ── Quy tắc AI Bổ sung 2: health_log.status == "sick" trong 3 ngày liên tiếp ──
    if (recentHealthLogs.length >= 3) {
      bool isSick3Days = true;
      for (int i = 0; i < 3; i++) {
        final status = recentHealthLogs[i].status.toLowerCase();
        if (status != 'sick' && status != 'ốm' && status != 'kém' && status != 'mệt') {
          isSick3Days = false;
          break;
        }
      }
      if (isSick3Days) {
        suggestions.add(AiSuggestion(
          category: 'Sức khỏe',
          priority: 'Cao',
          icon: '🚨',
          title: 'Dấu hiệu bệnh kéo dài',
          description: 'Thú cưng có dấu hiệu bệnh kéo dài liên tục 3 ngày. Bạn nên đưa bé đi khám thú y.',
          color: 0xFFFF7675,
        ));
      }
    }

    // ── Quy tắc AI Bổ sung 3: Không có activity_log trong 7 ngày ───────────
    if (activityLogs == null || activityLogs.isEmpty) {
      suggestions.add(AiSuggestion(
        category: 'Vận động',
        priority: 'Trung bình',
        icon: '🏃',
        title: 'Bé cần vận động thêm',
        description: 'Không ghi nhận hoạt động nào trong 7 ngày qua. Hãy thử dắt bé đi dạo 15 phút/ngày.',
        color: 0xFF74B9FF,
      ));
    }

    // ── Quy tắc AI Bổ sung 4: Bath reminder quá hạn > 14 ngày ──────────────
    final hasOverdueBath = upcomingReminders.any((r) =>
        (r.type == 'Tắm' || r.title.contains('Tắm')) &&
        !r.isDone &&
        now.difference(r.dateTime).inDays > 14);
    if (hasOverdueBath) {
      suggestions.add(AiSuggestion(
        category: 'Chăm sóc',
        priority: 'Trung bình',
        icon: '🛁',
        title: 'Đã lâu chưa tắm cho bé',
        description: 'Lịch nhắc tắm đã trễ hơn 14 ngày. Hãy vệ sinh, tắm sấy cho bé.',
        color: 0xFFFFD89B,
      ));
    }

    // ── Quy tắc chăm sóc định kỳ ─────────────────────────────────────────
    if (species == 'Chó') {
      suggestions.add(AiSuggestion(
        category: 'Chăm sóc',
        priority: 'Thấp',
        icon: '🛁',
        title: 'Lịch tắm gợi ý',
        description: breed == 'Poodle' || breed == 'Corgi'
            ? 'Poodle/Corgi nên tắm mỗi 2-3 tuần và cắt lông mỗi 6-8 tuần.'
            : 'Chó nên tắm mỗi 3-4 tuần. Kiểm tra và vệ sinh tai mỗi tuần.',
        color: 0xFF74B9FF,
      ));
    }

    if (species == 'Mèo') {
      suggestions.add(AiSuggestion(
        category: 'Chăm sóc',
        priority: 'Thấp',
        icon: '🪮',
        title: 'Chải lông định kỳ',
        description: 'Mèo cần chải lông 2-3 lần/tuần để tránh búi lông. '
            'Cắt móng mỗi 2-3 tuần. Kiểm tra tai và răng hàng tuần.',
        color: 0xFF55EFC4,
      ));
    }

    // ── Quy tắc dinh dưỡng ───────────────────────────────────────────────
    suggestions.add(AiSuggestion(
      category: 'Dinh dưỡng',
      priority: 'Thấp',
      icon: '💧',
      title: 'Lượng nước cần mỗi ngày',
      description: 'Thú cưng cần uống khoảng ${(weight * 50).toStringAsFixed(0)}ml nước mỗi ngày '
          '(~50ml/kg). Đảm bảo nước sạch luôn sẵn có.',
      color: 0xFF74B9FF,
    ));

    // ── Quy tắc thời tiết ───────────────────────────────────────────────
    final currentMonth = now.month;
    if (currentMonth >= 5 && currentMonth <= 8) {
      suggestions.add(AiSuggestion(
        category: 'Chăm sóc',
        priority: 'Trung bình',
        icon: '☀️',
        title: 'Mùa hè nắng nóng',
        description: 'Thời tiết đang nóng, hãy đảm bảo bé luôn ở nơi thoáng mát và có đủ nước. Hạn chế dắt đi dạo vào lúc nắng gắt.',
        color: 0xFFFF9F43,
      ));
    } else if (currentMonth >= 11 || currentMonth <= 2) {
      suggestions.add(AiSuggestion(
        category: 'Chăm sóc',
        priority: 'Trung bình',
        icon: '❄️',
        title: 'Mùa đông lạnh',
        description: 'Thời tiết lạnh, hãy giữ ấm cho bé, đặc biệt là khi ngủ. Tránh để bé nằm trực tiếp trên sàn lạnh.',
        color: 0xFF74B9FF,
      ));
    }

    return suggestions;
  }

  static _WeightRange? _getWeightRange(String species, String breed, int ageMonths) {
    if (species == 'Chó') {
      return switch (breed) {
        'Poodle' => _WeightRange(2, 7),
        'Chihuahua' => _WeightRange(1.5, 3),
        'Pug' => _WeightRange(6, 9),
        'Corgi' => _WeightRange(10, 14),
        'Husky' => _WeightRange(16, 27),
        'Golden Retriever' => _WeightRange(25, 35),
        'Shiba Inu' => _WeightRange(7, 11),
        _ => null,
      };
    }
    if (species == 'Mèo') {
      return switch (breed) {
        'Mèo Anh lông ngắn' || 'Persian' => _WeightRange(3.5, 6),
        'Scottish Fold' || 'Ragdoll' => _WeightRange(3, 7),
        'Munchkin' => _WeightRange(2.5, 4.5),
        'Bengal' => _WeightRange(4, 7),
        _ => _WeightRange(3, 5),
      };
    }
    return null;
  }
}

class _WeightRange {
  final double min, max;
  _WeightRange(this.min, this.max);
}

/// Gợi ý AI
class AiSuggestion {
  final String category;
  final String priority; // 'Cao' | 'Trung bình' | 'Thấp'
  final String icon;
  final String title;
  final String description;
  final int color; // hex color value

  const AiSuggestion({
    required this.category,
    required this.priority,
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
  });
}
