import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/pet_entity.dart';
import '../providers/pet_provider.dart';
import 'add_pet_screen.dart';
import '../../../health_tracking/presentation/screens/health_tracking_screen.dart';
import '../../../vaccine/presentation/screens/vaccine_screen.dart';
import '../../../reminder/presentation/providers/reminder_provider.dart';
import '../../../reminder/data/models/reminder_model.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';

class PetDetailScreen extends ConsumerStatefulWidget {
  final PetEntity pet;
  const PetDetailScreen({super.key, required this.pet});

  @override
  ConsumerState<PetDetailScreen> createState() => _PetDetailScreenState();
}

class _PetDetailScreenState extends ConsumerState<PetDetailScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _calculateAge(DateTime birthDate) {
    final now = DateTime.now();
    int years = now.year - birthDate.year;
    int months = now.month - birthDate.month;
    if (now.day < birthDate.day) {
      months--;
    }
    if (months < 0) {
      years--;
      months += 12;
    }
    if (years > 0) {
      return '$years tuổi${months > 0 ? ' $months th' : ''}';
    } else {
      return '$months tháng';
    }
  }

  @override
  Widget build(BuildContext context) {
    final age = _calculateAge(widget.pet.birthDate);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final emoji = widget.pet.species == 'Chó' ? '🐕' : '🐈';
    final authState = ref.watch(authControllerProvider);
    final currentUserId = authState.value?.id;
    final isOwner = widget.pet.ownerId == currentUserId;

    final gradient = widget.pet.species == 'Chó'
        ? [const Color(0xFFFFD89B), const Color(0xFFFF9F43)]
        : [const Color(0xFFf093fb), const Color(0xFFf5576c)];

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverAppBar(
              expandedHeight: 280,
              pinned: true,
              backgroundColor: widget.pet.species == 'Chó' ? const Color(0xFFFF9F43) : const Color(0xFFf5576c),
              leading: IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(color: Colors.black26, shape: BoxShape.circle),
                  child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16),
                ),
                onPressed: () => Navigator.pop(context),
              ),
              actions: [
                IconButton(
                  icon: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(color: Colors.black26, shape: BoxShape.circle),
                    child: const Icon(Icons.qr_code_2_rounded, color: Colors.white, size: 18),
                  ),
                  onPressed: () => _showQrDialog(context, widget.pet),
                  tooltip: 'Mã QR',
                ),
                if (isOwner)
                  IconButton(
                    icon: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(color: Colors.black26, shape: BoxShape.circle),
                      child: const Icon(Icons.edit_rounded, color: Colors.white, size: 18),
                    ),
                    onPressed: () => _navigateToEdit(context),
                    tooltip: 'Chỉnh sửa',
                  ),
                if (isOwner)
                  IconButton(
                    icon: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(color: Colors.black26, shape: BoxShape.circle),
                      child: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 18),
                    ),
                    onPressed: () => _confirmDelete(context),
                    tooltip: 'Xóa',
                  ),
                const SizedBox(width: 4),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: gradient,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 40),
                      Container(
                        width: 100, height: 100,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.25),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 3),
                        ),
                        child: Center(
                          child: widget.pet.avatar != null && widget.pet.avatar!.isNotEmpty
                              ? ClipOval(
                                  child: Image.network(
                                    widget.pet.avatar!,
                                    width: 100,
                                    height: 100,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Text(emoji, style: const TextStyle(fontSize: 48)),
                                  ),
                                )
                              : Text(emoji, style: const TextStyle(fontSize: 48)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.pet.name,
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white),
                      ),
                      Text(
                        '${widget.pet.species} • ${widget.pet.breed}',
                        style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.85)),
                      ),
                    ],
                  ),
                ),
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(48),
                child: Container(
                  color: isDark ? AppColors.backgroundDark : Colors.white,
                  child: TabBar(
                    controller: _tabController,
                    isScrollable: false,
                    labelColor: AppColors.primary,
                    unselectedLabelColor: AppColors.textSecondary,
                    indicatorColor: AppColors.primary,
                    indicatorSize: TabBarIndicatorSize.tab,
                    tabs: const [
                      Tab(text: 'Thông tin'),
                      Tab(text: 'Sức khỏe'),
                      Tab(text: 'Vaccine'),
                      Tab(text: 'Nhắc lịch'),
                    ],
                  ),
                ),
              ),
            ),
          ];
        },
        body: TabBarView(
          controller: _tabController,
          children: [
            // Tab 1: Thông tin
            _buildInfoTab(age, isOwner),
            // Tab 2: Sức khỏe
            HealthTrackingScreen(pet: widget.pet, hideAppBar: true),
            // Tab 3: Vaccine
            VaccineScreen(pet: widget.pet, hideAppBar: true),
            // Tab 4: Nhắc lịch
            _buildRemindersTab(isDark),
          ],
        ),
      ),
    );
  }

  // ── Tab 1: Thông tin ──
  Widget _buildInfoTab(String age, bool isOwner) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Thông tin cơ bản'),
          const SizedBox(height: 10),
          _buildInfoCard([
            _infoRow(Icons.pets_rounded, 'Loài', widget.pet.species),
            _infoRow(Icons.category_rounded, 'Giống', widget.pet.breed),
            _infoRow(
              widget.pet.gender == 'Đực' ? Icons.male_rounded : Icons.female_rounded,
              'Giới tính',
              widget.pet.gender,
              valueColor: widget.pet.gender == 'Đực' ? Colors.blue : Colors.pink,
            ),
            _infoRow(Icons.cake_rounded, 'Ngày sinh', DateFormat('dd/MM/yyyy').format(widget.pet.birthDate)),
            _infoRow(Icons.timelapse_rounded, 'Tuổi', age),
          ]),
          const SizedBox(height: 20),
          _sectionTitle('Ngoại hình & Cân nặng'),
          const SizedBox(height: 10),
          _buildInfoCard([
            _infoRow(Icons.palette_rounded, 'Màu lông', widget.pet.color),
            _infoRow(Icons.monitor_weight_rounded, 'Cân nặng hiện tại', '${widget.pet.weight} kg'),
          ]),
          const SizedBox(height: 20),
          _sectionTitle('Thông tin hệ thống'),
          const SizedBox(height: 10),
          _buildInfoCard([
            _infoRow(Icons.calendar_today_rounded, 'Ngày đăng ký', DateFormat('dd/MM/yyyy HH:mm').format(widget.pet.createdAt)),
            _infoRow(Icons.tag_rounded, 'Mã Pet ID', widget.pet.petId),
          ]),
          const SizedBox(height: 24),
          if (isOwner)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _navigateToEdit(context),
                icon: const Icon(Icons.edit_rounded, size: 20),
                label: const Text('Chỉnh sửa thông tin', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  // ── Tab 4: Nhắc lịch ──
  Widget _buildRemindersTab(bool isDark) {
    final allReminders = ref.watch(reminderControllerProvider).value ?? [];
    final petReminders = allReminders.where((r) => r.petId == widget.pet.petId).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.small(
        onPressed: () => _showAddReminderSheet(context),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: petReminders.isEmpty
          ? const Center(
              child: Text('Chưa có nhắc nhở nào cho bé', style: TextStyle(color: AppColors.textSecondary)),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
              itemCount: petReminders.length,
              itemBuilder: (context, index) {
                final r = petReminders[index];
                IconData typeIcon = Icons.notifications_rounded;
                if (r.type == 'Thuốc') typeIcon = Icons.medication_rounded;
                if (r.type == 'Khám định kỳ') typeIcon = Icons.local_hospital_rounded;
                if (r.type == 'Tắm') typeIcon = Icons.bathtub_rounded;
                if (r.type == 'Cắt móng') typeIcon = Icons.content_cut_rounded;
                if (r.type == 'Vaccine') typeIcon = Icons.vaccines_rounded;

                final statusColor = r.isDone ? AppColors.success : (r.dateTime.isBefore(DateTime.now()) ? AppColors.error : AppColors.primary);

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceDark : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.1), shape: BoxShape.circle),
                        child: Icon(typeIcon, color: statusColor, size: 20),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              r.title,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                decoration: r.isDone ? TextDecoration.lineThrough : null,
                                color: r.isDone ? AppColors.textSecondary : null,
                              ),
                            ),
                            Text(
                              DateFormat('HH:mm dd/MM/yyyy').format(r.dateTime),
                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      Checkbox(
                        value: r.isDone,
                        activeColor: AppColors.success,
                        onChanged: (val) {
                          if (val != null) {
                            ref.read(reminderControllerProvider.notifier).toggleDone(r.reminderId, val);
                          }
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                        onPressed: () {
                          ref.read(reminderControllerProvider.notifier).delete(r.reminderId);
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  bool _isReminderSheetOpen = false;
  bool _isPickerOpen = false;

  // ── Show Add Reminder Sheet ──
  void _showAddReminderSheet(BuildContext context) async {
    if (_isReminderSheetOpen) return;
    _isReminderSheetOpen = true;

    final titleCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    String selectedType = 'Thuốc';
    DateTime selectedDate = DateTime.now().add(const Duration(hours: 1));
    bool isRepeat = false;

    final types = ['Thuốc', 'Khám định kỳ', 'Tắm', 'Cắt móng', 'Vaccine', 'Khác'];

    try {
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setBS) => Container(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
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
                        const Text('Thêm nhắc nhở mới', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Tiêu đề nhắc nhở',
                        prefixIcon: Icon(Icons.notifications_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text('Chọn loại:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textSecondary)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: types.map((t) {
                        final sel = t == selectedType;
                        return ChoiceChip(
                          label: Text(t),
                          selected: sel,
                          onSelected: (selected) {
                            if (selected) setBS(() => selectedType = t);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    // Date Time Picker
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

                          final d = await showDatePicker(
                            context: ctx,
                            initialDate: safeInitial,
                            firstDate: first,
                            lastDate: last,
                          );
                          if (d != null && ctx.mounted) {
                            final t = await showTimePicker(
                              context: ctx,
                              initialTime: TimeOfDay.fromDateTime(selectedDate),
                            );
                            if (t != null) {
                              setBS(() {
                                selectedDate = DateTime(d.year, d.month, d.day, t.hour, t.minute);
                              });
                            }
                          }
                        } catch (_) {
                        } finally {
                          _isPickerOpen = false;
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.access_time_rounded, color: AppColors.primary),
                            const SizedBox(width: 12),
                            Text(
                              DateFormat('HH:mm - dd/MM/yyyy').format(selectedDate),
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            const Spacer(),
                            const Icon(Icons.edit, size: 16),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  TextFormField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(labelText: 'Ghi chú', prefixIcon: Icon(Icons.edit_note)),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        if (titleCtrl.text.trim().isEmpty) return;
                        final r = ReminderModel(
                          reminderId: '',
                          petId: widget.pet.petId,
                          petName: widget.pet.name,
                          title: titleCtrl.text.trim(),
                          type: selectedType,
                          dateTime: selectedDate,
                          isRepeat: isRepeat,
                          isDone: false,
                          note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
                        );
                        final notifier = ref.read(reminderControllerProvider.notifier);
                        await notifier.add(r);
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                        }
                      },
                      child: const Text('Lưu nhắc nhở', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  } finally {
    _isReminderSheetOpen = false;
  }
  }

  // ── Helper UI Widgets ──
  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
    );
  }

  Widget _buildInfoCard(List<Widget> children) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _infoRow(IconData icon, String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 18),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          const Spacer(),
          Text(
            value,
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: valueColor),
          ),
        ],
      ),
    );
  }

  void _showQrDialog(BuildContext context, PetEntity pet) {
    final jsonStr = jsonEncode({
      'petId': pet.petId,
      'name': pet.name,
      'breed': pet.breed,
      'age': _calculateAge(pet.birthDate),
      'healthScore': 90,
      'ownerContact': pet.ownerId,
    });
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Center(child: Text('Mã QR của ${pet.name}')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 200,
              height: 200,
              child: QrImageView(
                data: jsonStr,
                version: QrVersions.auto,
                size: 200.0,
              ),
            ),
            const SizedBox(height: 12),
            const Text('Người khác có thể quét mã này để xem thông tin thú cưng nhanh chóng.',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Đóng')),
        ],
      ),
    );
  }

  void _navigateToEdit(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddPetScreen(petToEdit: widget.pet),
      ),
    ).then((_) {
      // Refresh pet info
      ref.read(petControllerProvider.notifier).refreshPets();
    });
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận xóa'),
        content: Text('Bạn có chắc chắn muốn xóa bé ${widget.pet.name}? Dữ liệu này không thể khôi phục.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          TextButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              final messenger = ScaffoldMessenger.of(context);
              Navigator.pop(ctx); // Close dialog
              final ok = await ref.read(petControllerProvider.notifier).deletePet(widget.pet.petId);
              if (mounted) {
                if (ok) {
                  navigator.pop(); // Close detail screen
                } else {
                  messenger.showSnackBar(const SnackBar(content: Text('Xóa thất bại!')));
                }
              }
            },
            child: const Text('Xóa', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}
