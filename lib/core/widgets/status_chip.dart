import 'package:flutter/material.dart';
import '../constants/app_strings.dart';
import '../theme/app_theme.dart';

class StatusChip extends StatelessWidget {
  final String status;
  final bool isValidated;
  final bool isSmall;

  const StatusChip({
    super.key,
    required this.status,
    this.isValidated = false,
    this.isSmall = false,
  });

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color textColor;
    IconData icon;
    String label;

    final normStatus = status.toLowerCase();

    if (normStatus == 'present' || normStatus == 'présent') {
      bg = AppTheme.statusPresentBg;
      textColor = AppTheme.statusPresentText;
      icon = Icons.check_circle_outline_rounded;
      label = AppStrings.statusPresent;
    } else if (normStatus == 'absent') {
      bg = AppTheme.statusAbsentBg;
      textColor = AppTheme.statusAbsentText;
      icon = Icons.cancel_outlined;
      label = AppStrings.statusAbsent;
    } else if (normStatus == 'late' || normStatus == 'retard' || normStatus == 'en retard') {
      bg = AppTheme.statusLateBg;
      textColor = AppTheme.statusLateText;
      icon = Icons.access_time_rounded;
      label = AppStrings.statusLate;
    } else if (normStatus == 'excused' || normStatus == 'excusé') {
      bg = AppTheme.statusExcusedBg;
      textColor = AppTheme.statusExcusedText;
      icon = Icons.task_alt_rounded;
      label = AppStrings.statusExcused;
    } else {
      bg = AppTheme.statusPendingBg;
      textColor = AppTheme.statusPendingText;
      icon = Icons.hourglass_empty_rounded;
      label = AppStrings.statusPending;
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isSmall ? 8 : 12,
        vertical: isSmall ? 3 : 6,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: textColor.withOpacity(0.2),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: isSmall ? 13 : 16, color: textColor),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.w600,
              fontSize: isSmall ? 11 : 12,
            ),
          ),
          if (isValidated) ...[
            const SizedBox(width: 4),
            Icon(Icons.check, size: isSmall ? 12 : 14, color: textColor),
          ],
        ],
      ),
    );
  }
}
