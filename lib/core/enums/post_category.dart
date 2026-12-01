import 'package:flutter/material.dart';

/// Enhanced Enum kategori publikasi informasi pada UNHASPACE (6 kategori resmi).
enum PostCategory {
  announcement(
    firestoreValue: 'announcement',
    label: 'Pengumuman',
    color: Color(0xFF801D35),
    icon: Icons.campaign_rounded,
  ),
  assignment(
    firestoreValue: 'assignment',
    label: 'Tugas',
    color: Color(0xFFD97706),
    icon: Icons.assignment_rounded,
  ),
  schedule(
    firestoreValue: 'schedule',
    label: 'Jadwal',
    color: Color(0xFF2563EB),
    icon: Icons.schedule_rounded,
  ),
  classroom(
    firestoreValue: 'classroom',
    label: 'Ruang Kelas',
    color: Color(0xFF0F766E),
    icon: Icons.meeting_room_rounded,
  ),
  studyMaterial(
    firestoreValue: 'studyMaterial',
    label: 'Materi Kuliah',
    color: Color(0xFF7C3AED),
    icon: Icons.menu_book_rounded,
  ),
  other(
    firestoreValue: 'other',
    label: 'Lainnya',
    color: Color(0xFF525252),
    icon: Icons.more_horiz_rounded,
  );

  const PostCategory({
    required this.firestoreValue,
    required this.label,
    required this.color,
    required this.icon,
  });

  final String firestoreValue;
  final String label;
  final Color color;
  final IconData icon;

  /// Konversi string dari Firestore menjadi [PostCategory] dengan fallback [PostCategory.other].
  static PostCategory fromString(String? value) {
    if (value == null) return PostCategory.other;
    final normalized = value.trim().toLowerCase();
    if (normalized == 'study_material' || normalized == 'studymaterial') {
      return PostCategory.studyMaterial;
    }
    for (final category in PostCategory.values) {
      if (category.firestoreValue.toLowerCase() == normalized) {
        return category;
      }
    }
    return PostCategory.other;
  }
}
