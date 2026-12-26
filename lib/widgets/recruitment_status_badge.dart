import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class RecruitmentStatusBadge extends StatelessWidget {
  const RecruitmentStatusBadge({
    super.key,
    required this.isClosed,
    required this.label,
    this.compact = false,
  });

  final bool isClosed;
  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final bgColor = isClosed
        ? AppColors.recruitmentClosedFill
        : AppColors.recruitmentOpenSoftBg;
    final borderColor = isClosed
        ? AppColors.recruitmentClosedText
        : AppColors.recruitmentOpenBorder;
    final fgColor = isClosed ? Colors.white : AppColors.recruitmentOpenText;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 11,
        vertical: compact ? 4 : 5,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isClosed ? Icons.lock : Icons.check_circle,
            size: compact ? 12 : 14,
            color: fgColor,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontSize: compact ? 11.5 : 12.5,
              fontWeight: FontWeight.w800,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }
}
