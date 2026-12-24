import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/constants/pet_constants.dart';
import '../../../../core/utils/validators.dart';
import '../../domain/entities/pet_entity.dart';
import '../providers/pet_provider.dart';

/// Màn hình thêm mới / chỉnh sửa thú cưng
class AddPetScreen extends ConsumerStatefulWidget {
  final PetEntity? petToEdit; // null = thêm mới, non-null = chỉnh sửa

  const AddPetScreen({super.key, this.petToEdit});

  @override
  ConsumerState<AddPetScreen> createState() => _AddPetScreenState();
}

class _AddPetScreenState extends ConsumerState<AddPetScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _weightController = TextEditingController();
  final _colorController = TextEditingController();
  final _avatarController = TextEditingController();

  String _selectedSpecies = PetConstants.species.first;
  String _selectedBreed = PetConstants.dogBreeds.first;
  String _selectedGender = PetConstants.genders.first;
  DateTime _birthDate = DateTime.now().subtract(const Duration(days: 365));
  bool _isLoading = false;

  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;

  bool get _isEditing => widget.petToEdit != null;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..forward();
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeOut);

    _avatarController.addListener(() => setState(() {}));

    if (_isEditing) {
      final pet = widget.petToEdit!;
      _nameController.text = pet.name;
      _weightController.text = pet.weight.toString();
      _colorController.text = pet.color;
      _avatarController.text = pet.avatar ?? '';
      _selectedSpecies = pet.species;
      _selectedGender = pet.gender;
      _birthDate = pet.birthDate;

      // Tìm giống trong danh sách, fallback về giống đầu tiên
      final breeds = PetConstants.getBreedsForSpecies(pet.species);
      _selectedBreed =
          breeds.contains(pet.breed) ? pet.breed : breeds.first;
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    _nameController.dispose();
    _weightController.dispose();
    _colorController.dispose();
    _avatarController.dispose();
    super.dispose();
  }

  // Khi đổi loài → reset giống
  void _onSpeciesChanged(String? newSpecies) {
    if (newSpecies == null) return;
    setState(() {
      _selectedSpecies = newSpecies;
      _selectedBreed = PetConstants.getBreedsForSpecies(newSpecies).first;
    });
  }

  Future<void> _pickBirthDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      helpText: 'Chọn ngày sinh thú cưng',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.primary,
            onPrimary: Colors.white,
            surface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null && picked != _birthDate) {
      setState(() => _birthDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final weightVal = double.tryParse(_weightController.text.trim());
    if (weightVal == null || weightVal <= 0) {
      _showError('Cân nặng không hợp lệ.');
      return;
    }

    setState(() => _isLoading = true);

    final avatarStr = _avatarController.text.trim();
    final pet = PetEntity(
      petId: _isEditing ? widget.petToEdit!.petId : '',
      ownerId: _isEditing ? widget.petToEdit!.ownerId : '',
      name: _nameController.text.trim(),
      species: _selectedSpecies,
      breed: _selectedBreed,
      gender: _selectedGender,
      birthDate: _birthDate,
      weight: weightVal,
      color: _colorController.text.trim(),
      avatar: avatarStr.isNotEmpty ? avatarStr : null,
      createdAt: _isEditing ? widget.petToEdit!.createdAt : DateTime.now(),
      updatedAt: DateTime.now(),
    );

    bool success;
    if (_isEditing) {
      success = await ref.read(petControllerProvider.notifier).updatePet(pet);
    } else {
      success = await ref.read(petControllerProvider.notifier).addPet(pet);
    }

    if (mounted) {
      setState(() => _isLoading = false);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEditing
                  ? '✅ Cập nhật thú cưng thành công!'
                  : '🎉 Thêm thú cưng thành công!',
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
        Navigator.pop(context, true); // Trả về true để báo success
      } else {
        final err =
            ref.read(petControllerProvider).error?.toString() ??
            'Lỗi không xác định';
        _showError(err);
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('❌ $message'),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final breeds = PetConstants.getBreedsForSpecies(_selectedSpecies);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Chỉnh sửa thú cưng' : 'Thêm thú cưng mới',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textPrimary,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_isEditing)
            TextButton(
              onPressed: _isLoading ? null : _submit,
              child: const Text(
                'Lưu',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeAnim,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Avatar emoji ────────────────────────────────────────
                Center(
                  child: Hero(
                    tag: widget.petToEdit != null
                        ? 'pet_avatar_${widget.petToEdit!.petId}'
                        : 'pet_avatar_new',
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: _selectedSpecies == 'Chó'
                              ? [const Color(0xFFFFD89B), const Color(0xFFFF9F43)]
                              : [const Color(0xFFf093fb), const Color(0xFFf5576c)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.3),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Center(
                        child: _avatarController.text.trim().isNotEmpty
                            ? ClipOval(
                                child: Image.network(
                                  _avatarController.text.trim(),
                                  width: 100,
                                  height: 100,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Text(
                                    PetConstants.getSpeciesEmoji(_selectedSpecies),
                                    style: const TextStyle(fontSize: 50),
                                  ),
                                ),
                              )
                            : Text(
                                PetConstants.getSpeciesEmoji(_selectedSpecies),
                                style: const TextStyle(fontSize: 50),
                              ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // ── Loài ────────────────────────────────────────────────
                _sectionLabel('Loài thú cưng *'),
                const SizedBox(height: 8),
                Row(
                  children: PetConstants.species.map((s) {
                    final selected = s == _selectedSpecies;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => _onSpeciesChanged(s),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            gradient: selected
                                ? AppColors.primaryGradient
                                : null,
                            color: selected ? null : Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selected
                                  ? Colors.transparent
                                  : Colors.grey.shade300,
                            ),
                            boxShadow: selected
                                ? [
                                    BoxShadow(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.3),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                : [],
                          ),
                          child: Column(
                            children: [
                              Text(
                                PetConstants.getSpeciesEmoji(s),
                                style: const TextStyle(fontSize: 28),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                s,
                                style: TextStyle(
                                  color: selected
                                      ? Colors.white
                                      : AppColors.textSecondary,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.normal,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),

                // ── Tên ─────────────────────────────────────────────────
                _sectionLabel('Tên thú cưng *'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: _inputDecoration(
                    hint: 'VD: Mochi, Cún, Kitty...',
                    icon: Icons.pets_rounded,
                  ),
                  validator: (v) => AppValidators.validateRequired(v, 'tên'),
                ),
                const SizedBox(height: 16),

                // ── Link ảnh đại diện (URL) ─────────────────────────────
                _sectionLabel('Link ảnh đại diện (URL)'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _avatarController,
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.next,
                  decoration: _inputDecoration(
                    hint: 'https://example.com/pet_avatar.jpg',
                    icon: Icons.image_outlined,
                  ),
                ),
                const SizedBox(height: 16),

                // ── Giống ────────────────────────────────────────────────
                _sectionLabel('Giống *'),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _selectedBreed,
                  decoration: _inputDecoration(
                    hint: 'Chọn giống',
                    icon: Icons.category_rounded,
                  ),
                  items: breeds
                      .map(
                        (b) => DropdownMenuItem(
                          value: b,
                          child: Text(b),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedBreed = v!),
                  validator: (v) => v == null ? 'Vui lòng chọn giống.' : null,
                  isExpanded: true,
                  icon: const Icon(Icons.keyboard_arrow_down_rounded,
                      color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),

                // ── Giới tính ────────────────────────────────────────────
                _sectionLabel('Giới tính'),
                const SizedBox(height: 8),
                Row(
                  children: PetConstants.genders.map((g) {
                    final selected = g == _selectedGender;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedGender = g),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: selected
                                ? (g == 'Đực'
                                    ? Colors.blue.shade400
                                    : Colors.pink.shade300)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected
                                  ? Colors.transparent
                                  : Colors.grey.shade300,
                            ),
                            boxShadow: selected
                                ? [
                                    BoxShadow(
                                      color:
                                          (g == 'Đực'
                                                  ? Colors.blue
                                                  : Colors.pink)
                                              .withValues(alpha: 0.3),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                : [],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                g == 'Đực'
                                    ? Icons.male_rounded
                                    : Icons.female_rounded,
                                color: selected
                                    ? Colors.white
                                    : AppColors.textSecondary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                g,
                                style: TextStyle(
                                  color: selected
                                      ? Colors.white
                                      : AppColors.textSecondary,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.normal,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                // ── Ngày sinh ────────────────────────────────────────────
                _sectionLabel('Ngày sinh'),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: _pickBirthDate,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.cake_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          DateFormat('dd/MM/yyyy').format(_birthDate),
                          style: const TextStyle(
                            fontSize: 15,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _calculateAge(_birthDate),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.edit_calendar_rounded,
                          color: AppColors.textSecondary,
                          size: 16,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // ── Cân nặng ─────────────────────────────────────────────
                _sectionLabel('Cân nặng (kg) *'),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _weightController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  decoration: _inputDecoration(
                    hint: 'VD: 3.5',
                    icon: Icons.monitor_weight_rounded,
                  ),
                  validator: (v) =>
                      AppValidators.validatePositiveNumber(v, 'cân nặng'),
                ),
                const SizedBox(height: 16),

                // ── Màu lông ─────────────────────────────────────────────
                _sectionLabel('Màu lông / Màu sắc *'),
                const SizedBox(height: 8),
                // Quick color chips
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: PetConstants.commonColors.map((c) {
                    final selected = _colorController.text == c;
                    return GestureDetector(
                      onTap: () =>
                          setState(() => _colorController.text = c),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary
                              : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : Colors.grey.shade300,
                          ),
                        ),
                        child: Text(
                          c,
                          style: TextStyle(
                            fontSize: 12,
                            color: selected
                                ? Colors.white
                                : AppColors.textSecondary,
                            fontWeight: selected
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _colorController,
                  textInputAction: TextInputAction.done,
                  decoration: _inputDecoration(
                    hint: 'VD: Vàng, Trắng đen, Xám...',
                    icon: Icons.palette_rounded,
                  ),
                  validator: (v) =>
                      AppValidators.validateRequired(v, 'màu lông'),
                ),
                const SizedBox(height: 32),

                // ── Nút submit ───────────────────────────────────────────
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _submit,
                    icon: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Icon(
                            _isEditing
                                ? Icons.save_rounded
                                : Icons.add_circle_outline_rounded,
                            size: 20,
                          ),
                    label: Text(
                      _isEditing ? 'Cập nhật' : 'Thêm thú cưng',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  Widget _sectionLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
        letterSpacing: 0.2,
      ),
    );
  }

  InputDecoration _inputDecoration(
      {required String hint, required IconData icon}) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, size: 20),
    );
  }

  String _calculateAge(DateTime birthDate) {
    final now = DateTime.now();
    final months =
        (now.year - birthDate.year) * 12 + (now.month - birthDate.month);
    if (months < 1) {
      final days = now.difference(birthDate).inDays;
      return '$days ngày tuổi';
    }
    if (months < 12) return '$months tháng tuổi';
    final y = months ~/ 12;
    final m = months % 12;
    return m > 0 ? '$y tuổi $m tháng' : '$y tuổi';
  }
}
