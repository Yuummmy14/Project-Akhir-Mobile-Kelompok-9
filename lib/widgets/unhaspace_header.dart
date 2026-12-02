import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Header brand khas UNHASPACE bergaya Warm Campus Editorial (kiri: logo + brand, kanan: label halaman + aksi).
class UnhaspaceHeader extends StatelessWidget {
  const UnhaspaceHeader({
    super.key,
    required this.sectionLabel,
    this.actions = const <Widget>[],
  });

  final String sectionLabel;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      color: AppColors.backgroundCream,
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primaryMaroon,
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: const Text(
              'U',
              style: TextStyle(
                color: AppColors.surfaceWhite,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'UNHASPACE',
                  style: TextStyle(
                    color: AppColors.primaryMaroon,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    letterSpacing: -0.2,
                  ),
                ),
                Text(
                  'UNIVERSITAS HASANUDDIN',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 9.5,
                    letterSpacing: 0.7,
                  ),
                ),
              ],
            ),
          ),
          Text(
            sectionLabel,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(width: 4),
            ...actions,
          ],
        ],
      ),
    );
  }
}
