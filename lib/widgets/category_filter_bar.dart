import 'package:flutter/material.dart';

import '../core/enums/post_category.dart';
import '../core/theme/app_theme.dart';

/// Bar filter kategori horizontal berisi pilihan "Semua" + 6 kategori [PostCategory].
class CategoryFilterBar extends StatelessWidget {
  const CategoryFilterBar({
    super.key,
    required this.selectedCategory,
    required this.onSelected,
  });

  final PostCategory? selectedCategory;
  final ValueChanged<PostCategory?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _FilterChipItem(
            label: 'Semua',
            isSelected: selectedCategory == null,
            onTap: () => onSelected(null),
          ),
          ...PostCategory.values.map(
            (category) => Padding(
              padding: const EdgeInsets.only(left: 8),
              child: _FilterChipItem(
                label: category.label,
                icon: category.icon,
                isSelected: selectedCategory == category,
                onTap: () => onSelected(
                  selectedCategory == category ? null : category,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  const _FilterChipItem({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      selected: isSelected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      avatar: icon != null
          ? Icon(
              icon,
              size: 16,
              color: isSelected
                  ? AppColors.surfaceWhite
                  : AppColors.primaryMaroon,
            )
          : null,
      label: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: isSelected ? AppColors.surfaceWhite : AppColors.textPrimary,
        ),
      ),
      backgroundColor: AppColors.surfaceWhite,
      selectedColor: AppColors.primaryMaroon,
      side: BorderSide(
        color: isSelected ? AppColors.primaryMaroon : AppColors.borderLight,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}
