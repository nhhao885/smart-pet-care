import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/services/gemini_service.dart';
import '../../domain/pet_ai_engine.dart';
import '../../../pet_management/domain/entities/pet_entity.dart';
import '../../../pet_management/presentation/providers/pet_provider.dart';
import '../../../health_tracking/presentation/providers/health_provider.dart';
import '../../../vaccine/data/models/vaccine_model.dart';
import '../../../vaccine/presentation/providers/vaccine_provider.dart';
import '../../../reminder/presentation/providers/reminder_provider.dart';

const _commonVaccines = [
  'Dại', '5 Bệnh (chó)', '7 Bệnh (chó)', 'Cúm mèo', 'Leukemia mèo',
  'Viêm phúc mạc truyền nhiễm (FIP)', 'Parvovirus', 'Khác',
];

/// Màn hình gợi ý AI (Rule-Based) — chọn thú cưng và xem phân tích
class AiRecommendationScreen extends ConsumerStatefulWidget {
  const AiRecommendationScreen({super.key});

  @override
  ConsumerState<AiRecommendationScreen> createState() => _AiRecommendationScreenState();
}

class _AiRecommendationScreenState extends ConsumerState<AiRecommendationScreen> {
  String? _selectedPetId;
  List<AiSuggestion> _suggestions = [];
  bool _isAnalyzing = false;
  bool _isVaccineSheetOpen = false;
  bool _isPickerOpen = false;

  final _apiKeyController = TextEditingController();
  bool _hasApiKey = false;
  bool _showApiKeyInput = false;

  @override
  void initState() {
    super.initState();
    _loadApiKey();
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _loadApiKey() async {
    final key = await GeminiService.getApiKey();
    if (key != null && key.isNotEmpty) {
      if (mounted) {
        setState(() {
          _apiKeyController.text = key;
          _hasApiKey = true;
        });
      }
    }
  }

  Future<void> _analyze() async {
    if (_selectedPetId == null) return;
    final pets = ref.read(petControllerProvider).value ?? [];
    if (pets.isEmpty) return;

    PetEntity pet = pets.first;
    for (final p in pets) {
      if (p.petId == _selectedPetId) {
        pet = p;
        break;
      }
    }

    setState(() => _isAnalyzing = true);

    try {
      // Load dữ liệu song song qua Future của Family Providers
      final results = await Future.wait([
        ref.read(vaccineControllerProvider(pet.petId).future),
        ref.read(healthLogControllerProvider(pet.petId).future),
        ref.read(weightLogControllerProvider(pet.petId).future),
        ref.read(reminderControllerProvider.future),
        Future.delayed(const Duration(milliseconds: 800)), // Tạo hiệu ứng phân tích
      ]);

      final vaccines = results[0] as List;
      final healthLogs = results[1] as List;
      final weightLogs = results[2] as List;
      final allReminders = results[3] as List;

      final petReminders = allReminders.where((r) => r.petId == pet.petId).toList();

      List<AiSuggestion> suggestions;
      final apiKey = _apiKeyController.text.trim();

      if (apiKey.isNotEmpty) {
        try {
          // Gọi API Gemini để phân tích y khoa thực tế
          suggestions = await GeminiService.getRecommendations(
            apiKey: apiKey,
            species: pet.species,
            breed: pet.breed,
            weight: pet.weight,
            birthDate: pet.birthDate,
            vaccines: vaccines,
            recentHealthLogs: healthLogs,
            upcomingReminders: petReminders,
            weightLogs: weightLogs,
          );

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('✅ Đã phân tích thành công bằng AI Gemini!'),
                backgroundColor: AppColors.success,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        } catch (geminiError) {
          debugPrint('Lỗi gọi Gemini API: $geminiError');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('⚠️ Lỗi Gemini: $geminiError. Đang tự động phân tích dự phòng...'),
                backgroundColor: AppColors.warning,
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 4),
              ),
            );
          }
          // Dự phòng (Rule-based)
          suggestions = PetAiEngine.generateSuggestions(
            species: pet.species,
            breed: pet.breed,
            weight: pet.weight,
            birthDate: pet.birthDate,
            vaccines: vaccines,
            recentHealthLogs: healthLogs,
            upcomingReminders: petReminders,
            weightLogs: weightLogs,
          );
        }
      } else {
        // Bộ quy tắc dự phòng offline (Rule-based)
        suggestions = PetAiEngine.generateSuggestions(
          species: pet.species,
          breed: pet.breed,
          weight: pet.weight,
          birthDate: pet.birthDate,
          vaccines: vaccines,
          recentHealthLogs: healthLogs,
          upcomingReminders: petReminders,
          weightLogs: weightLogs,
        );
      }

      if (mounted) {
        setState(() {
          _suggestions = suggestions;
          _isAnalyzing = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isAnalyzing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi khi phân tích dữ liệu: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Widget _buildApiKeyConfigCard(bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isDark ? Colors.grey.shade800 : Colors.grey.shade200),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, color: Color(0xFF6C5CE7), size: 18),
                  SizedBox(width: 8),
                  Text(
                    'Kích hoạt AI Gemini thực tế',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (_hasApiKey ? AppColors.success : Colors.grey.shade400).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _hasApiKey ? 'Đã bật' : 'Chưa bật',
                  style: TextStyle(
                    fontSize: 10,
                    color: _hasApiKey ? AppColors.success : AppColors.textSecondary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Bằng cách nhập API Key Gemini của bạn, trợ lý AI sẽ tự động phân tích chi tiết dữ liệu sức khỏe của thú cưng để đưa ra tư vấn y khoa thực tế, chính xác.',
            style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.45),
          ),
          if (_showApiKeyInput || !_hasApiKey) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 42,
                    child: TextFormField(
                      controller: _apiKeyController,
                      obscureText: true,
                      decoration: InputDecoration(
                        hintText: 'Nhập API Key (AIzaSy...)',
                        hintStyle: const TextStyle(fontSize: 13),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        filled: true,
                        fillColor: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.grey.shade50,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: isDark ? Colors.white10 : Colors.grey.shade300),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: isDark ? Colors.white10 : Colors.grey.shade300),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6C5CE7),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(60, 42),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  onPressed: () async {
                    final key = _apiKeyController.text.trim();
                    if (key.isNotEmpty) {
                      await GeminiService.saveApiKey(key);
                      setState(() {
                        _hasApiKey = true;
                        _showApiKeyInput = false;
                      });
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('✅ Đã lưu API Key Gemini thành công!')),
                        );
                      }
                    }
                  },
                  child: const Text('Lưu', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Vui lòng đăng nhập Google AI Studio tại https://aistudio.google.com để lấy API key.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              child: const Text(
                '💡 Lấy khóa API miễn phí tại Google AI Studio',
                style: TextStyle(
                  fontSize: 11,
                  color: Color(0xFF6C5CE7),
                  fontWeight: FontWeight.bold,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => setState(() => _showApiKeyInput = true),
                icon: const Icon(Icons.edit_rounded, size: 14),
                label: const Text('Thay đổi API Key', style: TextStyle(fontSize: 12)),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF6C5CE7),
                  padding: EdgeInsets.zero,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pets = ref.watch(petControllerProvider).value ?? [];
    if (_selectedPetId == null && pets.isNotEmpty) {
      _selectedPetId = pets.first.petId;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          // ── AppBar ──────────────────────────────────────────────────────
          SliverAppBar(
            pinned: true,
            expandedHeight: 160,
            backgroundColor: const Color(0xFF6C5CE7),
            automaticallyImplyLeading: false,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF6C5CE7), Color(0xFFA29BFE)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text('🤖', style: TextStyle(fontSize: 24)),
                            ),
                            const SizedBox(width: 12),
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('AI Tư Vấn Sức Khỏe',
                                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
                                Text('Phân tích thông minh cho thú cưng',
                                    style: TextStyle(fontSize: 13, color: Colors.white70)),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildApiKeyConfigCard(isDark),
                  const SizedBox(height: 16),
                  // ── Chọn thú cưng ──────────────────────────────────────
                  const Text('Chọn thú cưng để phân tích',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),

                  if (pets.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceDark : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: isDark ? Colors.grey.shade800 : Colors.grey.shade200),
                      ),
                      child: Row(children: [
                        Text('🐾', style: TextStyle(fontSize: 24)),
                        SizedBox(width: 12),
                        Text('Chưa có thú cưng nào. Hãy thêm thú cưng trước.',
                            style: TextStyle(color: AppColors.textSecondary)),
                      ]),
                    )
                  else ...[
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: pets.map((p) {
                          final sel = p.petId == _selectedPetId;
                          return GestureDetector(
                            onTap: () => setState(() {
                              _selectedPetId = p.petId;
                              _suggestions = [];
                            }),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsets.only(right: 10),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              decoration: BoxDecoration(
                                gradient: sel
                                    ? const LinearGradient(colors: [Color(0xFF6C5CE7), Color(0xFFA29BFE)])
                                    : null,
                                color: sel ? null : (isDark ? AppColors.surfaceDark : Colors.white),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: sel ? Colors.transparent : (isDark ? Colors.grey.shade800 : Colors.grey.shade300)),
                                boxShadow: sel ? [BoxShadow(color: const Color(0xFF6C5CE7).withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 3))] : [],
                              ),
                              child: Row(children: [
                                Text(p.species == 'Chó' ? '🐕' : '🐈', style: const TextStyle(fontSize: 18)),
                                const SizedBox(width: 8),
                                Text(p.name, style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: sel ? Colors.white : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimary),
                                )),
                              ]),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Nút phân tích
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6C5CE7),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 50),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: _selectedPetId == null || _isAnalyzing ? null : _analyze,
                        icon: _isAnalyzing
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                            : const Icon(Icons.psychology_rounded, size: 20),
                        label: Text(
                          _isAnalyzing ? 'Đang phân tích...' : 'Phân tích sức khỏe',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                      ),
                    ),
                  ],

                  // ── Kết quả gợi ý ─────────────────────────────────────
                  if (_suggestions.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        const Text('Kết quả phân tích',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: const Color(0xFF6C5CE7).withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
                          child: Text('${_suggestions.length} gợi ý',
                              style: const TextStyle(fontSize: 12, color: Color(0xFF6C5CE7), fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ..._suggestions.map((s) {
                      PetEntity selectedPet = pets.first;
                      for (final p in pets) {
                        if (p.petId == _selectedPetId) {
                          selectedPet = p;
                          break;
                        }
                      }
                      return _SuggestionCard(
                        suggestion: s,
                        onScheduleVaccine: () => _showAddVaccineSheet(selectedPet),
                      );
                    }),
                  ],

                  if (_suggestions.isEmpty && !_isAnalyzing && _selectedPetId != null) ...[
                    const SizedBox(height: 32),
                    Center(
                      child: Column(children: [
                        const Text('🤖', style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 12),
                        const Text('Nhấn "Phân tích sức khỏe" để xem gợi ý',
                            style: TextStyle(color: AppColors.textSecondary)),
                      ]),
                    ),
                  ],
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddVaccineSheet(PetEntity pet) async {
    if (_isVaccineSheetOpen) return;
    _isVaccineSheetOpen = true;

    String selectedVaccine = _commonVaccines.first;
    final customCtrl = TextEditingController();
    final clinicCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    DateTime vaccineDate = DateTime.now();
    DateTime? nextDate = DateTime.now().add(const Duration(days: 30));

    try {
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setBS) {
            final isCustom = selectedVaccine == 'Khác';
            return Container(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Đặt lịch tiêm vaccine — ${pet.name}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                          IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                        ],
                      ),
                      const SizedBox(height: 14),

                      const Text('Loại vaccine', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textSecondary, fontSize: 13)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6, runSpacing: 6,
                        children: _commonVaccines.map((v) {
                          final sel = v == selectedVaccine;
                          return GestureDetector(
                            onTap: () => setBS(() => selectedVaccine = v),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: sel ? AppColors.primary : Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: sel ? AppColors.primary : Colors.grey.shade300),
                              ),
                              child: Text(v, style: TextStyle(
                                color: sel ? Colors.white : AppColors.textSecondary,
                                fontWeight: sel ? FontWeight.w600 : FontWeight.normal,
                                fontSize: 13,
                              )),
                            ),
                          );
                        }).toList(),
                      ),
                      if (isCustom) ...[
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: customCtrl,
                          decoration: const InputDecoration(labelText: 'Tên vaccine khác', prefixIcon: Icon(Icons.vaccines_rounded)),
                        ),
                      ],
                      const SizedBox(height: 14),

                      _datePicker(ctx, 'Ngày tiêm', vaccineDate, (d) => setBS(() => vaccineDate = d)),
                      const SizedBox(height: 10),
                      _datePicker(ctx, 'Ngày tiêm tiếp (tuỳ chọn)', nextDate, (d) => setBS(() => nextDate = d), allowClear: true),
                      const SizedBox(height: 10),
                      TextFormField(controller: clinicCtrl, decoration: const InputDecoration(labelText: 'Phòng khám', prefixIcon: Icon(Icons.local_hospital_rounded))),
                      const SizedBox(height: 10),
                      TextFormField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'Ghi chú', prefixIcon: Icon(Icons.note_outlined))),
                      const SizedBox(height: 20),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 48),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          icon: const Icon(Icons.vaccines_rounded, size: 18),
                          label: const Text('Lưu lịch tiêm', style: TextStyle(fontWeight: FontWeight.w700)),
                          onPressed: () async {
                            final name = isCustom ? customCtrl.text.trim() : selectedVaccine;
                            if (name.isEmpty) return;
                            Navigator.pop(ctx);
                            final v = VaccineModel(
                              vaccineId: '', petId: pet.petId, name: name,
                              date: vaccineDate, nextDate: nextDate,
                              clinic: clinicCtrl.text.trim().isEmpty ? null : clinicCtrl.text.trim(),
                              note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
                              status: VaccineModel.calcStatus(nextDate),
                            );
                            final ok = await ref.read(vaccineControllerProvider(pet.petId).notifier).add(v);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text(ok ? '✅ Đã đặt lịch tiêm vaccine thành công!' : '❌ Lỗi khi lưu'),
                                backgroundColor: ok ? AppColors.success : AppColors.error,
                                behavior: SnackBarBehavior.floating,
                              ));
                              _analyze(); // Phân tích lại để cập nhật gợi ý
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
    } finally {
      _isVaccineSheetOpen = false;
    }
  }

  Widget _datePicker(BuildContext ctx, String label, DateTime? value, Function(DateTime) onPick, {bool allowClear = false}) {
    return GestureDetector(
      onTap: () async {
        if (_isPickerOpen) return;
        _isPickerOpen = true;
        try {
          final now = DateTime.now();
          final initial = value ?? now;
          final first = DateTime(2015);
          final last = now.add(const Duration(days: 365 * 3));
          final safeInitial = initial.isBefore(first)
              ? first
              : (initial.isAfter(last) ? last : initial);

          final d = await showDatePicker(
            context: ctx,
            initialDate: safeInitial,
            firstDate: first,
            lastDate: last,
          );
          if (d != null) onPick(d);
        } catch (_) {
        } finally {
          _isPickerOpen = false;
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          const Icon(Icons.calendar_today_rounded, color: AppColors.primary, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(
            value != null ? '$label: ${DateFormat('dd/MM/yyyy').format(value)}' : label,
            style: TextStyle(color: value != null ? AppColors.textPrimary : AppColors.textSecondary),
          )),
          if (allowClear && value != null) const Icon(Icons.clear_rounded, size: 16, color: AppColors.textSecondary),
        ]),
      ),
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  final AiSuggestion suggestion;
  final VoidCallback? onScheduleVaccine;

  const _SuggestionCard({required this.suggestion, this.onScheduleVaccine});

  @override
  Widget build(BuildContext context) {
    final color = Color(suggestion.color);
    final priorityColor = suggestion.priority == 'Cao' ? AppColors.error
        : suggestion.priority == 'Trung bình' ? AppColors.warning : AppColors.success;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isVaccineRelated = suggestion.category.toLowerCase().contains('vaccine') ||
        suggestion.title.toLowerCase().contains('vaccine') ||
        suggestion.title.toLowerCase().contains('tiêm') ||
        suggestion.description.toLowerCase().contains('tiêm');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10, offset: const Offset(0, 4))],
        border: Border(left: BorderSide(color: color, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(suggestion.icon, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(suggestion.title,
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: priorityColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                child: Text(suggestion.priority,
                    style: TextStyle(fontSize: 11, color: priorityColor, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
            child: Text(suggestion.category, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 8),
          Text(suggestion.description,
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.55)),
          if (isVaccineRelated && onScheduleVaccine != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onScheduleVaccine,
                icon: const Icon(Icons.vaccines_rounded, size: 16),
                label: const Text('💉 Đặt lịch tiêm ngay', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 40),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
