import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/enums/user_role.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/state_widgets.dart';
import '../auth/login_screen.dart';
import 'profile_settings_screen.dart';

/// Halaman Profil Pengguna (FR-10, FR-11).
/// Menyediakan slot [onOpenManageCourses] (Orang 3) dan [userPostsSection] (Orang 2)
/// untuk integrasi lintas modul pada Milestone 2.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    this.onOpenManageCourses,
    this.userPostsSection,
  });

  final VoidCallback? onOpenManageCourses;
  final Widget? userPostsSection;

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Keluar dari Akun'),
          content: const Text('Apakah Anda yakin ingin keluar dari UNHASPACE?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            TextButton(
              key: const Key('confirm_logout_button'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.errorRed,
              ),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    await context.read<AuthProvider>().logout();
    if (!context.mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => const LoginScreen(),
      ),
      (route) => false,
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.currentUser;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profil')),
        body: EmptyStateWidget(
          icon: Icons.person_off_outlined,
          title: 'Belum Masuk Akun',
          subtitle: 'Silakan login terlebih dahulu untuk melihat profil Anda.',
          action: SizedBox(
            width: 180,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute<void>(
                    builder: (_) => const LoginScreen(),
                  ),
                  (route) => false,
                );
              },
              child: const Text('Ke Halaman Login'),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          IconButton(
            key: const Key('profile_settings_icon_button'),
            tooltip: 'Pengaturan Profil',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ProfileSettingsScreen(),
                ),
              );
            },
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: AppColors.primaryMaroon,
                        child: Text(
                          _initials(user.name),
                          style: const TextStyle(
                            color: AppColors.surfaceWhite,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.name,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${user.nim} • ${user.programStudy}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            _RoleBadge(role: user.role),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Row(
                    children: [
                      const Icon(
                        Icons.email_outlined,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          user.email,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  key: const Key('profile_settings_tile'),
                  leading: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.primaryMaroon,
                  ),
                  title: const Text('Pengaturan Profil'),
                  subtitle: const Text('Ubah nama tampilan akun'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ProfileSettingsScreen(),
                      ),
                    );
                  },
                ),
                if (authProvider.isAdmin) ...[
                  const Divider(height: 1),
                  ListTile(
                    key: const Key('admin_manage_courses_tile'),
                    leading: const Icon(
                      Icons.admin_panel_settings_outlined,
                      color: AppColors.primaryMaroon,
                    ),
                    title: const Text('Kelola Mata Kuliah'),
                    subtitle: const Text('Menu khusus Administrator'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: onOpenManageCourses ??
                        () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Halaman Kelola Mata Kuliah akan terhubung pada integrasi modul Courses.',
                              ),
                            ),
                          );
                        },
                  ),
                ],
                const Divider(height: 1),
                ListTile(
                  key: const Key('profile_logout_tile'),
                  leading: const Icon(
                    Icons.logout_rounded,
                    color: AppColors.errorRed,
                  ),
                  title: const Text(
                    'Keluar',
                    style: TextStyle(color: AppColors.errorRed),
                  ),
                  onTap: () => _confirmLogout(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Riwayat Publikasi Saya',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          userPostsSection ??
              const Card(
                child: EmptyStateWidget(
                  icon: Icons.article_outlined,
                  title: 'Belum Ada Riwayat Publikasi',
                  subtitle:
                      'Publikasi informasi yang Anda buat akan tampil di sini.',
                ),
              ),
        ],
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final isAdmin = role.isAdmin;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isAdmin
            ? AppColors.primaryMaroon.withValues(alpha: 0.12)
            : AppColors.backgroundCream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isAdmin ? AppColors.primaryMaroon : AppColors.borderLight,
        ),
      ),
      child: Text(
        role.label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isAdmin ? AppColors.primaryMaroon : AppColors.textSecondary,
        ),
      ),
    );
  }
}
