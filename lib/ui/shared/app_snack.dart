import 'package:material_ui/material_ui.dart';

import '../../core/design/app_colors.dart';
import '../../core/design/app_typography.dart';

/// Floating navy confirmation bar with an icon, title and optional subtitle.
SnackBar appSnackBar({
  required IconData icon,
  required String title,
  String? subtitle,
  bool error = false,
}) {
  final iconColor = error ? const Color(0xFFFFC66B) : const Color(0xFF7BE0A3);
  return SnackBar(
    behavior: SnackBarBehavior.floating,
    backgroundColor: AppColors.navy,
    elevation: 0,
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    duration: const Duration(seconds: 3),
    content: Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.22),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 18, color: iconColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyStrong.copyWith(
                  color: AppColors.white,
                ),
              ),
              if (subtitle != null && subtitle.isNotEmpty)
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.white.withValues(alpha: 0.72),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}
