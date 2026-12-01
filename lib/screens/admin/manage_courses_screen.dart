import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/course_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/course_provider.dart';
import '../../widgets/state_widgets.dart';

/// Halaman khusus Administrator untuk mengelola daftar mata kuliah (`FR-14`).
class ManageCoursesScreen extends StatefulWidget {
  const ManageCoursesScreen({super.key});

  @override
  State<ManageCoursesScreen> createState() => _ManageCoursesScreenState();
}

class _ManageCoursesScreenState extends State<ManageCoursesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final courseProvider = context.read<CourseProvider>();
      if (courseProvider.state.isInitial) {
        courseProvider.listenToCourses();
      }
    });
  }

  Future<void> _seedCourses() async {
    final courseProvider = context.read<CourseProvider>();
    final count = await courseProvider.seedInitialCourses();
    if (!mounted) return;

    if (count > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$count mata kuliah awal berhasil ditambahkan.'),
          backgroundColor: AppColors.successGreen,
        ),
      );
    } else if (count == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Koleksi mata kuliah sudah terisi.'),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            courseProvider.actionError ?? 'Gagal mengisi data awal.',
          ),
          backgroundColor: AppColors.errorRed,
        ),
      );
    }
  }

  Future<void> _showCourseDialog({CourseModel? existing}) async {
    final formKey = GlobalKey<FormState>();
    final codeController =
        TextEditingController(text: existing?.courseCode ?? '');
    final nameController =
        TextEditingController(text: existing?.courseName ?? '');
    final prodiController = TextEditingController(
      text: existing?.programStudy ?? 'Teknik Informatika',
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            existing == null ? 'Tambah Mata Kuliah' : 'Edit Mata Kuliah',
          ),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    key: const Key('course_code_field'),
                    controller: codeController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Kode Mata Kuliah',
                      hintText: 'Contoh: IF3201',
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? 'Kode mata kuliah wajib diisi.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const Key('course_name_field'),
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Mata Kuliah',
                      hintText: 'Contoh: Pemrograman Mobile',
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? 'Nama mata kuliah wajib diisi.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const Key('course_prodi_field'),
                    controller: prodiController,
                    decoration: const InputDecoration(
                      labelText: 'Program Studi',
                      hintText: 'Contoh: Teknik Informatika',
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? 'Program studi wajib diisi.'
                        : null,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              key: const Key('save_course_dialog_button'),
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.of(dialogContext).pop(true);
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      codeController.dispose();
      nameController.dispose();
      prodiController.dispose();
      return;
    }

    final courseProvider = context.read<CourseProvider>();
    final target = CourseModel(
      courseId: existing?.courseId ?? '',
      courseCode: codeController.text.trim().toUpperCase(),
      courseName: nameController.text.trim(),
      programStudy: prodiController.text.trim(),
    );

    codeController.dispose();
    nameController.dispose();
    prodiController.dispose();

    final success = existing == null
        ? await courseProvider.createCourse(target)
        : await courseProvider.updateCourse(target);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? (existing == null
                  ? 'Mata kuliah berhasil ditambahkan.'
                  : 'Mata kuliah berhasil diperbarui.')
              : (courseProvider.actionError ?? 'Operasi mata kuliah gagal.'),
        ),
        backgroundColor: success ? AppColors.successGreen : AppColors.errorRed,
      ),
    );
  }

  Future<void> _confirmDelete(CourseModel course) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Mata Kuliah'),
          content: Text(
            'Yakin ingin menghapus "${course.courseName}"?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            TextButton(
              key: const Key('confirm_delete_course_button'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(foregroundColor: AppColors.errorRed),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final courseProvider = context.read<CourseProvider>();
    final success = await courseProvider.deleteCourse(course.courseId);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Mata kuliah berhasil dihapus.'
              : (courseProvider.actionError ?? 'Gagal menghapus mata kuliah.'),
        ),
        backgroundColor: success ? AppColors.successGreen : AppColors.errorRed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    if (!isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Kelola Mata Kuliah')),
        body: const EmptyStateWidget(
          icon: Icons.lock_outline_rounded,
          title: 'Akses Terbatas',
          subtitle: 'Halaman ini hanya dapat diakses oleh Administrator.',
        ),
      );
    }

    final courseProvider = context.watch<CourseProvider>();
    final state = courseProvider.state;
    final courses = courseProvider.courses;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Mata Kuliah'),
        actions: [
          IconButton(
            key: const Key('seed_courses_button'),
            tooltip: 'Seed Data Mata Kuliah Awal',
            onPressed: courseProvider.isSubmitting ? null : _seedCourses,
            icon: const Icon(Icons.auto_fix_high_rounded),
          ),
        ],
      ),
      body: state.isLoading && !state.hasData
          ? const LoadingWidget(message: 'Memuat data mata kuliah...')
          : state.hasError && !state.hasData
              ? ErrorStateWidget(
                  message: state.errorMessage ?? 'Gagal memuat mata kuliah.',
                  onRetry: courseProvider.refreshCourses,
                )
              : courses.isEmpty
                  ? EmptyStateWidget(
                      icon: Icons.menu_book_outlined,
                      title: 'Daftar Mata Kuliah Kosong',
                      subtitle:
                          'Tekan tombol + untuk menambah manual atau isi data awal otomatis.',
                      action: SizedBox(
                        width: 220,
                        child: OutlinedButton.icon(
                          onPressed:
                              courseProvider.isSubmitting ? null : _seedCourses,
                          icon: const Icon(Icons.auto_fix_high_rounded),
                          label: const Text('Seed Data Awal'),
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                      itemCount: courses.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final course = courses[index];
                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppColors.primaryMaroon
                                  .withValues(alpha: 0.12),
                              child: Text(
                                course.courseCode.isEmpty
                                    ? 'MK'
                                    : course.courseCode.substring(
                                        0,
                                        course.courseCode.length > 2
                                            ? 2
                                            : course.courseCode.length,
                                      ),
                                style: const TextStyle(
                                  color: AppColors.primaryMaroon,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            title: Text(
                              course.displayLabel,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(course.programStudy),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Edit',
                                  onPressed: () =>
                                      _showCourseDialog(existing: course),
                                  icon: const Icon(Icons.edit_outlined),
                                ),
                                IconButton(
                                  tooltip: 'Hapus',
                                  onPressed: () => _confirmDelete(course),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: AppColors.errorRed,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
      floatingActionButton: FloatingActionButton(
        key: const Key('add_course_fab'),
        backgroundColor: AppColors.primaryMaroon,
        foregroundColor: AppColors.surfaceWhite,
        tooltip: 'Tambah Mata Kuliah',
        onPressed: () => _showCourseDialog(),
        child: const Icon(Icons.add_rounded),
      ),
    );
  }
}
