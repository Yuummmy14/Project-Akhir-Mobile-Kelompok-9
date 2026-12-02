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
import 'create_post_screen.dart';

/// Halaman pengeditan publikasi informasi (FR-05).
class EditPostScreen extends StatefulWidget {
  const EditPostScreen({
    super.key,
    required this.post,
    this.courseOptions,
  });

  final PostModel post;
  final Map<String, String>? courseOptions;

  @override
  State<EditPostScreen> createState() => _EditPostScreenState();
}

class _EditPostScreenState extends State<EditPostScreen>
    with FormValidatorMixin {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  late PostCategory _selectedCategory;
  late String _selectedCourseId;
  DateTime? _selectedDeadline;

  AuthProvider? _safeAuthProvider(BuildContext context, {bool listen = true}) {
    try {
      return listen
          ? context.watch<AuthProvider>()
          : context.read<AuthProvider>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  Map<String, String> _allowedCourses(AuthProvider? authProvider) {
    final base = Map<String, String>.from(
      (widget.courseOptions != null && widget.courseOptions!.isNotEmpty)
          ? widget.courseOptions!
          : kDefaultCourseOptions,
    );

    final Map<String, String> filtered;
    if (authProvider == null || authProvider.isAdmin) {
      filtered = base;
    } else {
      final enrolledSet = authProvider.enrolledCourseIds.toSet();
      filtered = {
        for (final entry in base.entries)
          if (enrolledSet.contains(entry.key)) entry.key: entry.value,
      };
    }

    if (widget.post.courseId.isNotEmpty &&
        !filtered.containsKey(widget.post.courseId)) {
      filtered[widget.post.courseId] =
          base[widget.post.courseId] ?? widget.post.courseId;
    }
    return filtered;
  }

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.post.title);
    _descriptionController =
        TextEditingController(text: widget.post.description);
    _selectedCategory = widget.post.category;
    _selectedCourseId = widget.post.courseId.isNotEmpty
        ? widget.post.courseId
        : (widget.courseOptions?.keys.firstOrNull ??
            kDefaultCourseOptions.keys.first);
    _selectedDeadline = widget.post.deadline;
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

  Future<void> _save() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final authProvider = _safeAuthProvider(context, listen: false);
    if (authProvider != null &&
        !authProvider.isAdmin &&
        !authProvider.isEnrolledInCourse(_selectedCourseId)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Anda harus mengikuti mata kuliah tujuan untuk menyimpan perubahan.',
          ),
          backgroundColor: AppColors.errorRed,
        ),
      );
      return;
    }

    final postProvider = context.read<PostProvider>();
    final updatedPost = widget.post.copyWith(
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      category: _selectedCategory,
      courseId: _selectedCourseId,
      deadline: _selectedDeadline,
      clearDeadline: _selectedDeadline == null,
      updatedAt: DateTime.now(),
    );

    final success = await postProvider.updatePost(updatedPost);
    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Perubahan informasi berhasil disimpan.'),
          backgroundColor: AppColors.successGreen,
        ),
      );
      Navigator.of(context).pop(updatedPost);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            postProvider.actionError ?? 'Gagal memperbarui informasi.',
          ),
          backgroundColor: AppColors.errorRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = _safeAuthProvider(context, listen: true);
    final allowedCourses = _allowedCourses(authProvider);
    final isSubmitting = context.watch<PostProvider>().isSubmitting;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Informasi'),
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
                    TextFormField(
                      key: const Key('edit_post_title_field'),
                      controller: _titleController,
                      textInputAction: TextInputAction.next,
                      validator: validatePostTitle,
                      decoration: const InputDecoration(
                        labelText: 'Judul Informasi',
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
                      key: const Key('edit_post_category_dropdown'),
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
                      key: const Key('edit_post_course_dropdown'),
                      initialValue: _selectedCourseId,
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
                        if (value != null) {
                          setState(() {
                            _selectedCourseId = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      key: const Key('edit_post_description_field'),
                      controller: _descriptionController,
                      maxLines: 5,
                      minLines: 4,
                      validator: validatePostDescription,
                      decoration: const InputDecoration(
                        labelText: 'Deskripsi Lengkap',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 14),
                    InkWell(
                      key: const Key('edit_post_deadline_picker'),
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
                      key: const Key('edit_post_submit_button'),
                      onPressed: isSubmitting ? null : _save,
                      child: isSubmitting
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
        ),
      ),
    );
  }
}
