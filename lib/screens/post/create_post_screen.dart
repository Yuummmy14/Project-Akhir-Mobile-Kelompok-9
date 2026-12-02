import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/enums/post_category.dart';
import '../../core/extensions/datetime_extension.dart';
import '../../core/mixins/form_validator_mixin.dart';
import '../../core/theme/app_theme.dart';
import '../../models/holiday_model.dart';
import '../../models/post_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/holiday_provider.dart';
import '../../providers/post_provider.dart';
import '../../widgets/state_widgets.dart';

/// Daftar mata kuliah default sementara sebelum terhubung ke `CourseProvider` (Orang 3).
const Map<String, String> kDefaultCourseOptions = {
  'mk-mobile': 'Pemrograman Mobile',
  'mk-rpl': 'Rekayasa Perangkat Lunak',
  'mk-basdat': 'Basis Data',
  'mk-ai': 'Kecerdasan Buatan',
  'mk-jarkom': 'Jaringan Komputer',
  'mk-umum': 'Umum / Lintas Mata Kuliah',
};

/// Halaman pembuatan publikasi informasi baru (FR-04).
class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({
    super.key,
    this.courseOptions,
    this.initialCourseId,
    this.onExploreCoursesTap,
  });

  /// Peta `{courseId: courseName}` dari `CourseProvider` saat integrasi Milestone 2.
  final Map<String, String>? courseOptions;
  final String? initialCourseId;
  final VoidCallback? onExploreCoursesTap;

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen>
    with FormValidatorMixin {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  PostCategory _selectedCategory = PostCategory.announcement;
  String? _selectedCourseId;
  DateTime? _selectedDeadline;

  Map<String, String> _allowedCourses(AuthProvider authProvider) {
    final base = widget.courseOptions ?? kDefaultCourseOptions;
    if (authProvider.isAdmin) return base;

    final enrolledSet = authProvider.enrolledCourseIds.toSet();
    return {
      for (final entry in base.entries)
        if (enrolledSet.contains(entry.key)) entry.key: entry.value,
    };
  }

  String? _resolveSelectedCourseId(Map<String, String> allowedCourses) {
    if (allowedCourses.isEmpty) return null;
    if (_selectedCourseId != null &&
        allowedCourses.containsKey(_selectedCourseId)) {
      return _selectedCourseId;
    }
    if (widget.initialCourseId != null &&
        allowedCourses.containsKey(widget.initialCourseId)) {
      return widget.initialCourseId;
    }
    return allowedCourses.keys.first;
  }

  @override
  void initState() {
    super.initState();
    _selectedCourseId = widget.initialCourseId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDeadline ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (pickedDate == null || !mounted) return;

    final defaultTime = _selectedDeadline != null
        ? TimeOfDay.fromDateTime(_selectedDeadline!)
        : (_selectedCategory == PostCategory.assignment
            ? const TimeOfDay(hour: 23, minute: 59)
            : const TimeOfDay(hour: 8, minute: 0));

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: defaultTime,
    );
    if (!mounted) return;

    final effectiveTime = pickedTime ?? defaultTime;
    setState(() {
      _selectedDeadline = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        effectiveTime.hour,
        effectiveTime.minute,
      );
    });
  }

  HolidayModel? _safeHolidayOnDate(BuildContext context, DateTime date) {
    try {
      return context.watch<HolidayProvider>().holidayOnDate(date);
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> _submit() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final authProvider = context.read<AuthProvider>();
    final currentUser = authProvider.currentUser;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan login terlebih dahulu untuk membuat publikasi.'),
          backgroundColor: AppColors.errorRed,
        ),
      );
      return;
    }

    final allowedCourses = _allowedCourses(authProvider);
    final targetCourseId = _resolveSelectedCourseId(allowedCourses);
    if (!authProvider.isAdmin &&
        (targetCourseId == null ||
            !authProvider.isEnrolledInCourse(targetCourseId))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Anda hanya dapat mengunggah informasi pada mata kuliah yang Anda ikuti.',
          ),
          backgroundColor: AppColors.errorRed,
        ),
      );
      return;
    }

    final postProvider = context.read<PostProvider>();
    final now = DateTime.now();
    final newPost = PostModel(
      postId: '',
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      category: _selectedCategory,
      courseId: targetCourseId!,
      authorId: currentUser.uid,
      authorName: currentUser.name,
      deadline: _selectedDeadline,
      createdAt: now,
      updatedAt: now,
    );

    final success = await postProvider.createPost(newPost);
    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Informasi berhasil dipublikasikan.'),
          backgroundColor: AppColors.successGreen,
        ),
      );
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            postProvider.actionError ?? 'Gagal memublikasikan informasi.',
          ),
          backgroundColor: AppColors.errorRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final isSubmitting = context.watch<PostProvider>().isSubmitting;
    final allowedCourses = _allowedCourses(authProvider);
    final activeCourseId = _resolveSelectedCourseId(allowedCourses);

    if (allowedCourses.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Buat Informasi'),
        ),
        body: EmptyStateWidget(
          key: const Key('create_post_no_enrolled_courses'),
          icon: Icons.menu_book_outlined,
          title: 'Belum Mengikuti Mata Kuliah',
          subtitle:
              'Anda hanya dapat mengunggah informasi pada mata kuliah yang Anda ikuti. Silakan pilih mata kuliah di menu Courses terlebih dahulu.',
          action: SizedBox(
            width: 220,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                widget.onExploreCoursesTap?.call();
              },
              icon: Icon(
                widget.onExploreCoursesTap != null
                    ? Icons.menu_book_rounded
                    : Icons.arrow_back_rounded,
                size: 18,
              ),
              label: Text(
                widget.onExploreCoursesTap != null
                    ? 'Pilih Mata Kuliah'
                    : 'Kembali',
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Buat Informasi'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceWhite,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFEFE9E2)),
              boxShadow: AppColors.cardShadow,
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Bagikan Informasi Perkuliahan',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const Key('create_post_title_field'),
                      controller: _titleController,
                      textInputAction: TextInputAction.next,
                      validator: validatePostTitle,
                      decoration: const InputDecoration(
                        labelText: 'Judul Informasi',
                        hintText: 'Contoh: Perubahan Jadwal Pemrograman Mobile',
                        prefixIcon: Icon(Icons.title_rounded),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Kategori Informasi',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      key: const Key('create_post_category_dropdown'),
                      spacing: 8,
                      runSpacing: 8,
                      children: PostCategory.values.map((category) {
                        final selected = _selectedCategory == category;
                        return ChoiceChip(
                          selected: selected,
                          showCheckmark: false,
                          selectedColor: AppColors.primaryMaroon,
                          backgroundColor: AppColors.backgroundCream,
                          side: BorderSide(
                            color: selected
                                ? AppColors.primaryMaroon
                                : AppColors.borderLight,
                          ),
                          shape: const StadiumBorder(),
                          avatar: Icon(
                            category.icon,
                            size: 16,
                            color: selected
                                ? AppColors.surfaceWhite
                                : category.color,
                          ),
                          label: Text(
                            category.label,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? AppColors.surfaceWhite
                                  : AppColors.textPrimary,
                            ),
                          ),
                          onSelected: (_) {
                            setState(() {
                              _selectedCategory = category;
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      key: const Key('create_post_course_dropdown'),
                      initialValue: activeCourseId,
                      isExpanded: true,
                      validator: (val) => validateRequiredSelection<String>(
                        val,
                        fieldName: 'Mata kuliah',
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Mata Kuliah',
                        prefixIcon: Icon(Icons.menu_book_outlined),
                      ),
                      items: allowedCourses.entries
                          .map(
                            (entry) => DropdownMenuItem<String>(
                              value: entry.key,
                              child: Text(
                                entry.value,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedCourseId = value;
                        });
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      key: const Key('create_post_description_field'),
                      controller: _descriptionController,
                      maxLines: 5,
                      minLines: 4,
                      validator: validatePostDescription,
                      decoration: const InputDecoration(
                        labelText: 'Deskripsi Lengkap',
                        hintText:
                            'Tuliskan detail jadwal, ruang kelas, tugas, atau tautan materi...',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 14),
                    InkWell(
                      key: const Key('create_post_deadline_picker'),
                      onTap: _pickDeadline,
                      borderRadius: BorderRadius.circular(12),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Tanggal & Jam Tenggat (Opsional)',
                          prefixIcon: const Icon(Icons.event_outlined),
                          suffixIcon: _selectedDeadline != null
                              ? IconButton(
                                  tooltip: 'Hapus tanggal',
                                  onPressed: () {
                                    setState(() {
                                      _selectedDeadline = null;
                                    });
                                  },
                                  icon: const Icon(Icons.clear_rounded),
                                )
                              : null,
                        ),
                        child: Text(
                          _selectedDeadline != null
                              ? _selectedDeadline!.formatTanggalLengkap()
                              : 'Pilih tanggal & jam jika ada tenggat',
                          style: TextStyle(
                            color: _selectedDeadline != null
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    if (_selectedDeadline != null)
                      Builder(
                        builder: (context) {
                          final holiday =
                              _safeHolidayOnDate(context, _selectedDeadline!);
                          if (holiday == null) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF8E1),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFFFFD54F),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.warning_amber_rounded,
                                    color: Color(0xFFE65100),
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Perhatian: tanggal ini bertepatan dengan libur nasional (${holiday.localName}).',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF5D4037),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    const SizedBox(height: 22),
                    ElevatedButton(
                      key: const Key('create_post_submit_button'),
                      onPressed: isSubmitting ? null : _submit,
                      child: isSubmitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: AppColors.surfaceWhite,
                              ),
                            )
                          : const Text('Publikasikan'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
