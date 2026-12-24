import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/reminder_model.dart';
import '../providers/reminder_provider.dart';
import '../../../pet_management/presentation/providers/pet_provider.dart';

const _types = ['Thuốc', 'Khám định kỳ', 'Tắm', 'Cắt móng', 'Vaccine', 'Khác'];
const _typeIcons = {
  'Thuốc': Icons.medication_rounded,
  'Khám định kỳ': Icons.local_hospital_rounded,
  'Tắm': Icons.bathtub_rounded,
  'Cắt móng': Icons.content_cut_rounded,
  'Vaccine': Icons.vaccines_rounded,
  'Khác': Icons.notifications_rounded,
};

/// Màn hình quản lý nhắc nhở
class ReminderScreen extends ConsumerStatefulWidget {
  const ReminderScreen({super.key});

  @override
  ConsumerState<ReminderScreen> createState() => _ReminderScreenState();
}

class _ReminderScreenState extends ConsumerState<ReminderScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    Future.microtask(() => ref.read(reminderControllerProvider.notifier).refresh());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  bool _isSheetOpen = false;
  bool _isPickerOpen = false;

  void _showAddSheet() async {
    if (_isSheetOpen) return;
    _isSheetOpen = true;

    String selectedType = _types.first;
    String? selectedPetId;
    String selectedPetName = '';
    final titleCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    DateTime selectedDate = DateTime.now().add(const Duration(hours: 1));
    bool isRepeat = false;
    String repeatUnit = 'ngày';
    int repeatValue = 1;

    final pets = ref.read(petControllerProvider).value ?? [];

    try {
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setBS) => Container(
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
                        const Text('Thêm nhắc nhở', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                        IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Chọn thú cưng
                    if (pets.isNotEmpty) ...[
                      const Text('Thú cưng', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textSecondary, fontSize: 13)),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: pets.map((p) {
                            final sel = p.petId == selectedPetId;
                            return GestureDetector(
                              onTap: () => setBS(() { selectedPetId = p.petId; selectedPetName = p.name; }),
                              child: Container(
                                margin: const EdgeInsets.only(right: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: sel ? AppColors.primary : Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: sel ? AppColors.primary : Colors.grey.shade300),
                                ),
                                child: Row(children: [
                                  Text(p.species == 'Chó' ? '🐕' : '🐈', style: const TextStyle(fontSize: 14)),
                                  const SizedBox(width: 6),
                                  Text(p.name, style: TextStyle(color: sel ? Colors.white : AppColors.textSecondary, fontWeight: sel ? FontWeight.w700 : FontWeight.normal)),
                                ]),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Loại nhắc nhở
                    const Text('Loại nhắc nhở', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textSecondary, fontSize: 13)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6, runSpacing: 6,
                      children: _types.map((t) {
                        final sel = t == selectedType;
                        return GestureDetector(
                          onTap: () {
                            setBS(() => selectedType = t);
                            if (titleCtrl.text.isEmpty) titleCtrl.text = t;
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: sel ? AppColors.primary.withValues(alpha: 0.12) : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: sel ? AppColors.primary : Colors.grey.shade300),
                            ),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Icon(_typeIcons[t], size: 14, color: sel ? AppColors.primary : AppColors.textSecondary),
                              const SizedBox(width: 5),
                              Text(t, style: TextStyle(color: sel ? AppColors.primary : AppColors.textSecondary, fontWeight: sel ? FontWeight.w600 : FontWeight.normal, fontSize: 13)),
                            ]),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),

                    // Tiêu đề
                    TextFormField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(labelText: 'Tiêu đề nhắc nhở', prefixIcon: Icon(Icons.title_rounded)),
                    ),
                    const SizedBox(height: 10),

                    // Thời gian
                    GestureDetector(
                      onTap: () async {
                        if (_isPickerOpen) return;
                        _isPickerOpen = true;
                        try {
                          final now = DateTime.now();
                          final first = DateTime(now.year - 1, now.month, now.day);
                          final last = now.add(const Duration(days: 365 * 2));
                          final safeInitial = selectedDate.isBefore(first)
                              ? first
                              : (selectedDate.isAfter(last) ? last : selectedDate);

                          final d = await showDatePicker(context: ctx, initialDate: safeInitial, firstDate: first, lastDate: last);
                          if (d == null) return;
                          if (!ctx.mounted) return;
                          final t = await showTimePicker(context: ctx, initialTime: TimeOfDay.fromDateTime(selectedDate));
                          if (t != null) {
                            setBS(() => selectedDate = DateTime(d.year, d.month, d.day, t.hour, t.minute));
                          }
                        } catch (_) {
                        } finally {
                          _isPickerOpen = false;
                        }
                      },
                      child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(12)),
                      child: Row(children: [
                        const Icon(Icons.access_time_rounded, color: AppColors.primary, size: 18),
                        const SizedBox(width: 10),
                        Text(DateFormat('dd/MM/yyyy HH:mm').format(selectedDate),
                            style: const TextStyle(fontSize: 14)),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Lặp lại
                  Row(
                    children: [
                      Switch(
                        value: isRepeat,
                        onChanged: (v) => setBS(() => isRepeat = v),
                        activeThumbColor: AppColors.primary,
                      ),
                      const Text('Lặp lại', style: TextStyle(fontWeight: FontWeight.w600)),
                      if (isRepeat) ...[
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 55,
                          child: TextFormField(
                            initialValue: '1',
                            keyboardType: TextInputType.number,
                            onChanged: (v) => repeatValue = int.tryParse(v) ?? 1,
                            decoration: const InputDecoration(isDense: true),
                          ),
                        ),
                        const SizedBox(width: 8),
                        DropdownButton<String>(
                          value: repeatUnit,
                          underline: const SizedBox.shrink(),
                          items: ['ngày', 'tuần', 'tháng'].map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                          onChanged: (u) => setBS(() => repeatUnit = u!),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(labelText: 'Ghi chú', prefixIcon: Icon(Icons.note_outlined)),
                  ),
                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.notifications_active_rounded, size: 18),
                      label: const Text('Đặt nhắc nhở', style: TextStyle(fontWeight: FontWeight.w700)),
                      onPressed: () async {
                        if (titleCtrl.text.trim().isEmpty) return;
                        Navigator.pop(ctx);
                        final model = ReminderModel(
                          reminderId: '', petId: selectedPetId ?? '', petName: selectedPetName,
                          title: titleCtrl.text.trim(), type: selectedType,
                          dateTime: selectedDate, isRepeat: isRepeat,
                          repeatUnit: isRepeat ? repeatUnit : null,
                          repeatValue: isRepeat ? repeatValue : null,
                          isDone: false,
                          note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
                        );
                        final ok = await ref.read(reminderControllerProvider.notifier).add(model);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text(ok ? '✅ Đã đặt nhắc nhở' : '❌ Lỗi'),
                            backgroundColor: ok ? AppColors.success : AppColors.error,
                          ));
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  } finally {
    _isSheetOpen = false;
  }
  }

  @override
  Widget build(BuildContext context) {
    final reminders = ref.watch(reminderControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Nhắc nhở', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        backgroundColor: Colors.transparent,
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          tabs: const [Tab(text: 'Sắp tới'), Tab(text: 'Đã xong')],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddSheet,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('Thêm nhắc nhở', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: reminders.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (e, _) => Center(child: Text('Lỗi: $e')),
        data: (list) {
          final pending = list.where((r) => !r.isDone).toList();
          final done = list.where((r) => r.isDone).toList();
          return TabBarView(
            controller: _tabController,
            children: [
              _ReminderList(reminders: pending, ref: ref, isDoneTab: false),
              _ReminderList(reminders: done, ref: ref, isDoneTab: true),
            ],
          );
        },
      ),
    );
  }
}

class _ReminderList extends StatelessWidget {
  final List reminders;
  final WidgetRef ref;
  final bool isDoneTab;
  const _ReminderList({required this.reminders, required this.ref, required this.isDoneTab});

  @override
  Widget build(BuildContext context) {
    if (reminders.isEmpty) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.notifications_none_rounded, size: 64, color: AppColors.primary.withValues(alpha: 0.3)),
        const SizedBox(height: 16),
        Text(isDoneTab ? 'Chưa có nhắc nhở nào hoàn thành' : 'Không có nhắc nhở nào',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 15)),
      ]));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
      itemCount: reminders.length,
      itemBuilder: (_, i) {
        final r = reminders[i];
        final isPast = r.dateTime.isBefore(DateTime.now());
        final color = isPast && !r.isDone ? AppColors.error : r.isDone ? AppColors.success : AppColors.primary;
        final icon = _typeIcons[r.type] ?? Icons.notifications_rounded;

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8)],
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            leading: Container(
              width: 44, height: 44,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 22),
            ),
            title: Text(r.title, style: TextStyle(
              fontWeight: FontWeight.w700,
              color: r.isDone ? AppColors.textSecondary : AppColors.textPrimary,
              decoration: r.isDone ? TextDecoration.lineThrough : null,
            )),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(DateFormat('HH:mm - dd/MM/yyyy').format(r.dateTime),
                    style: TextStyle(fontSize: 12, color: isPast && !r.isDone ? AppColors.error : AppColors.textSecondary)),
                if (r.petName.isNotEmpty)
                  Text('🐾 ${r.petName}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                if (r.isRepeat)
                  Text('🔄 Lặp ${r.repeatValue} ${r.repeatUnit}', style: const TextStyle(fontSize: 11, color: AppColors.accent)),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Checkbox(
                  value: r.isDone,
                  activeColor: AppColors.success,
                  onChanged: (v) => ref.read(reminderControllerProvider.notifier).toggleDone(r.reminderId, v ?? false),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                  onPressed: () => ref.read(reminderControllerProvider.notifier).delete(r.reminderId),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
