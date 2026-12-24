import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../../../main.dart';

/// Màn hình hồ sơ người dùng
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final user = authState.value;
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // ── Header ────────────────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            backgroundColor: AppColors.primary,
            automaticallyImplyLeading: false,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
                child: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 20),
                      // Avatar
                      Container(
                        width: 88,
                        height: 88,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.3),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 2.5),
                        ),
                        child: Center(
                          child: user?.avatar != null && user!.avatar!.isNotEmpty
                              ? ClipOval(child: Image.network(
                                  user.avatar!,
                                  width: 88, height: 88, fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Text(
                                    user.name.isNotEmpty == true ? user.name[0].toUpperCase() : '🐾',
                                    style: const TextStyle(fontSize: 38, color: Colors.white, fontWeight: FontWeight.w800),
                                  ),
                                ))
                              : Text(
                                  user?.name.isNotEmpty == true ? user!.name[0].toUpperCase() : '🐾',
                                  style: const TextStyle(fontSize: 38, color: Colors.white, fontWeight: FontWeight.w800),
                                ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        user?.name ?? 'Người dùng',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white),
                      ),
                      Text(
                        user?.email ?? '',
                        style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.8)),
                      ),
                    ],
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
                  const SizedBox(height: 8),

                  // ── Cài đặt ──────────────────────────────────────────
                  _sectionTitle('Cài đặt'),
                  const SizedBox(height: 10),
                  _SettingsCard(children: [
                    _SettingsTile(
                      icon: Icons.dark_mode_rounded,
                      title: 'Chế độ tối',
                      trailing: Switch(
                        value: isDark,
                        activeThumbColor: AppColors.primary,
                        onChanged: (v) {
                          ref.read(themeModeProvider.notifier).toggle();
                        },
                      ),
                    ),
                    _SettingsTile(
                      icon: Icons.notifications_rounded,
                      title: 'Thông báo',
                      subtitle: 'Quản lý nhắc nhở',
                      onTap: () {},
                    ),
                    _SettingsTile(
                      icon: Icons.language_rounded,
                      title: 'Ngôn ngữ',
                      subtitle: 'Tiếng Việt',
                      onTap: () {},
                    ),
                  ]),
                  const SizedBox(height: 16),

                  // ── Tài khoản ─────────────────────────────────────────
                  _sectionTitle('Tài khoản'),
                  const SizedBox(height: 10),
                  _SettingsCard(children: [
                    _SettingsTile(
                      icon: Icons.person_outline_rounded,
                      title: 'Chỉnh sửa hồ sơ',
                      onTap: () => _showEditProfile(context, ref, user?.name ?? '', user?.avatar),
                    ),
                    _SettingsTile(
                      icon: Icons.lock_outline_rounded,
                      title: 'Đổi mật khẩu',
                      subtitle: 'Gửi email đặt lại mật khẩu',
                      onTap: () async {
                        final email = user?.email ?? '';
                        if (email.isEmpty) return;
                        final err = await ref.read(authControllerProvider.notifier).resetPassword(email);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text(err == null ? '✅ Email đặt lại đã được gửi!' : '❌ $err'),
                            backgroundColor: err == null ? AppColors.success : AppColors.error,
                          ));
                        }
                      },
                    ),
                  ]),
                  const SizedBox(height: 16),

                  // ── Thông tin ứng dụng ────────────────────────────────
                  _sectionTitle('Về ứng dụng'),
                  const SizedBox(height: 10),
                  _SettingsCard(children: [
                    const _SettingsTile(icon: Icons.info_outline_rounded, title: 'Phiên bản', subtitle: '1.0.0'),
                    const _SettingsTile(icon: Icons.school_rounded, title: 'Dự án', subtitle: 'Đồ án Hệ Thống Thông Tin'),
                  ]),
                  const SizedBox(height: 24),

                  // ── Đăng xuất ─────────────────────────────────────────
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _confirmLogout(context, ref),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                        minimumSize: const Size(double.infinity, 52),
                      ),
                      icon: const Icon(Icons.logout_rounded, size: 20),
                      label: const Text('Đăng xuất', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    ),
                  ),
                  const SizedBox(height: 32),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) => Text(title,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 0.5));

  void _showEditProfile(BuildContext context, WidgetRef ref, String currentName, String? currentAvatar) {
    final nameCtrl = TextEditingController(text: currentName);
    final avatarCtrl = TextEditingController(text: currentAvatar ?? '');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Chỉnh sửa hồ sơ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Họ và tên', prefixIcon: Icon(Icons.person_outline_rounded)),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: avatarCtrl,
                decoration: const InputDecoration(
                  labelText: 'Link ảnh đại diện (URL)',
                  hintText: 'https://example.com/avatar.jpg',
                  prefixIcon: Icon(Icons.image_outlined),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final newName = nameCtrl.text.trim();
                    if (newName.isEmpty) return;
                    Navigator.pop(ctx);
                    
                    final newAvatar = avatarCtrl.text.trim();
                    final error = await ref.read(authControllerProvider.notifier).updateProfile(
                      name: newName,
                      avatar: newAvatar.isEmpty ? null : newAvatar,
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(error == null ? '✅ Đã cập nhật hồ sơ' : '❌ Lỗi: $error'),
                          backgroundColor: error == null ? AppColors.success : AppColors.error,
                        ),
                      );
                    }
                  },
                  child: const Text('Lưu', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Đăng xuất', style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text('Bạn có chắc muốn đăng xuất?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Đăng xuất', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authControllerProvider.notifier).logout();
    }
  }
}

// ── Widget helpers ────────────────────────────────────────────────────────────

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          for (int i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1) Divider(height: 1, indent: 56, color: Colors.grey.shade100),
          ],
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Container(
        width: 38, height: 38,
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AppColors.primary, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.textPrimary)),
      subtitle: subtitle != null ? Text(subtitle!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)) : null,
      trailing: trailing ?? (onTap != null ? const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.textSecondary) : null),
      onTap: onTap,
    );
  }
}
