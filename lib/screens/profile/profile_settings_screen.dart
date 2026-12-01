import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/mixins/form_validator_mixin.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/notification_service.dart';

/// Halaman pengaturan profil untuk mengubah nama tampilan dan pengaturan notifikasi (FR-10, FR-12).
class ProfileSettingsScreen extends StatefulWidget {
  const ProfileSettingsScreen({
    super.key,
    this.notificationService,
  });

  final NotificationService? notificationService;

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen>
    with FormValidatorMixin {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late bool _notificationsEnabled;

  NotificationService get _notificationService =>
      widget.notificationService ?? NotificationService.instance;

  @override
  void initState() {
    super.initState();
    final currentName = context.read<AuthProvider>().currentUser?.name ?? '';
    _nameController = TextEditingController(text: currentName);
    _notificationsEnabled = _notificationService.notificationsEnabled;
  }

  Future<void> _toggleNotifications(bool value) async {
    setState(() {
      _notificationsEnabled = value;
    });
    await _notificationService.setNotificationsEnabled(value);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          value
              ? 'Notifikasi informasi baru diaktifkan.'
              : 'Notifikasi informasi baru dinonaktifkan.',
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final authProvider = context.read<AuthProvider>();
    final success = await authProvider.updateDisplayName(_nameController.text);

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nama tampilan berhasil diperbarui.'),
          backgroundColor: AppColors.successGreen,
        ),
      );
      Navigator.of(context).pop();
    } else {
      final message =
          authProvider.errorMessage ?? 'Gagal memperbarui nama tampilan.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.errorRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.currentUser;
    final isLoading = authProvider.isLoading;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan Profil'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Ubah Nama Tampilan',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Perubahan nama akan disinkronkan ke profil dan riwayat publikasi Anda.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        key: const Key('profile_settings_name_field'),
                        controller: _nameController,
                        validator: validateName,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _save(),
                        decoration: const InputDecoration(
                          labelText: 'Nama Tampilan',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton(
                        key: const Key('profile_settings_save_button'),
                        onPressed: isLoading ? null : _save,
                        child: isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: AppColors.surfaceWhite,
                                ),
                              )
                            : const Text('Simpan Perubahan'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: SwitchListTile(
                  key: const Key('notification_toggle_switch'),
                  activeThumbColor: AppColors.primaryMaroon,
                  secondary: const Icon(
                    Icons.notifications_active_outlined,
                    color: AppColors.primaryMaroon,
                  ),
                  title: const Text(
                    'Notifikasi Informasi Baru',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Terima pengumuman perkuliahan dan pengingat tenggat tugas.',
                  ),
                  value: _notificationsEnabled,
                  onChanged: _toggleNotifications,
                ),
              ),
            ),
            if (user != null) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Informasi Akun',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      _ReadOnlyRow(label: 'NIM', value: user.nim),
                      const Divider(height: 18),
                      _ReadOnlyRow(label: 'Email', value: user.email),
                      const Divider(height: 18),
                      _ReadOnlyRow(
                        label: 'Program Studi',
                        value: user.programStudy,
                      ),
                      const Divider(height: 18),
                      _ReadOnlyRow(label: 'Peran', value: user.role.label),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReadOnlyRow extends StatelessWidget {
  const _ReadOnlyRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 112,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        Expanded(
          child: Text(
            value.isEmpty ? '-' : value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
          ),
        ),
      ],
    );
  }
}
