import 'package:flutter/material.dart';
import '../../domain/entities/pet_entity.dart';
import '../../../../../core/theme/app_colors.dart';

/// Card hiển thị thú cưng trong danh sách
class PetCard extends StatelessWidget {
  final PetEntity pet;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const PetCard({
    super.key,
    required this.pet,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final age = _calculateAge(pet.birthDate);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          children: [
            // ── Main row ────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 8, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Avatar thú cưng
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: _speciesGradient(pet.species),
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Center(
                      child: pet.avatar != null && pet.avatar!.isNotEmpty
                          ? ClipOval(
                              child: Image.network(
                                pet.avatar!,
                                width: 68,
                                height: 68,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Text(
                                  _speciesEmoji(pet.species),
                                  style: const TextStyle(fontSize: 32),
                                ),
                              ),
                            )
                          : Text(
                              _speciesEmoji(pet.species),
                              style: const TextStyle(fontSize: 32),
                            ),
                    ),
                  ),
                  const SizedBox(width: 14),

                  // Thông tin
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                pet.name,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            // Badge giới tính
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: pet.gender == 'Đực'
                                    ? Colors.blue.shade50
                                    : Colors.pink.shade50,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    pet.gender == 'Đực'
                                        ? Icons.male_rounded
                                        : Icons.female_rounded,
                                    size: 13,
                                    color: pet.gender == 'Đực'
                                        ? Colors.blue.shade400
                                        : Colors.pink.shade400,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    pet.gender,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: pet.gender == 'Đực'
                                          ? Colors.blue.shade500
                                          : Colors.pink.shade400,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${pet.species} • ${pet.breed}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        // Chips thông tin (Scroll chiều ngang phòng tràn viền)
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          child: Row(
                            children: [
                              _infoChip(
                                icon: Icons.monitor_weight_rounded,
                                label: '${pet.weight} kg',
                              ),
                              const SizedBox(width: 6),
                              _infoChip(
                                icon: Icons.cake_rounded,
                                label: age,
                              ),
                              const SizedBox(width: 6),
                              _infoChip(
                                icon: Icons.palette_rounded,
                                label: pet.color.contains('(') ? pet.color.split('(').first.trim() : pet.color,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Action row ───────────────────────────────────────────────
            Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(20),
                ),
              ),
              child: Row(
                children: [
                  // Nút xem chi tiết
                  Expanded(
                    child: InkWell(
                      onTap: onTap,
                      borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.visibility_outlined,
                              size: 15,
                              color: AppColors.accent,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Xem chi tiết',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.accent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  Container(width: 1, height: 24, color: Colors.grey.shade200),

                  // Nút chỉnh sửa
                  Expanded(
                    child: InkWell(
                      onTap: onEdit,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(
                              Icons.edit_outlined,
                              size: 15,
                              color: AppColors.primary,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Chỉnh sửa',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  Container(width: 1, height: 24, color: Colors.grey.shade200),

                  // Nút xóa
                  Expanded(
                    child: InkWell(
                      onTap: onDelete,
                      borderRadius: const BorderRadius.only(
                        bottomRight: Radius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(
                              Icons.delete_outline_rounded,
                              size: 15,
                              color: AppColors.error,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Xóa',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.error,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoChip({required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: AppColors.primary),
          const SizedBox(width: 3),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  String _calculateAge(DateTime birthDate) {
    final now = DateTime.now();
    final months =
        (now.year - birthDate.year) * 12 + (now.month - birthDate.month);
    if (months < 1) {
      return '${now.difference(birthDate).inDays} ngày';
    }
    if (months < 12) return '$months tháng';
    final y = months ~/ 12;
    final m = months % 12;
    return m > 0 ? '$y tuổi $m tháng' : '$y tuổi';
  }

  String _speciesEmoji(String species) {
    if (species == 'Chó') return '🐕';
    if (species == 'Mèo') return '🐈';
    return '🐾';
  }

  List<Color> _speciesGradient(String species) {
    if (species == 'Chó') {
      return [const Color(0xFFFFD89B), const Color(0xFFFF9F43)];
    }
    if (species == 'Mèo') {
      return [const Color(0xFFf093fb), const Color(0xFFf5576c)];
    }
    return [
      AppColors.primary.withValues(alpha: 0.4),
      AppColors.secondary.withValues(alpha: 0.4),
    ];
  }
}
