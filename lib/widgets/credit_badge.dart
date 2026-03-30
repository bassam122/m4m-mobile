import 'package:flutter/material.dart';
import '../main.dart';

class CreditBadge extends StatelessWidget {
  final int  credits;
  final bool loading;

  const CreditBadge({
    super.key,
    required this.credits,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final isLow = credits < 3;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isLow
            ? AppTheme.error.withOpacity(0.08)
            : AppTheme.accent.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isLow
              ? AppTheme.error.withOpacity(0.4)
              : AppTheme.accent.withOpacity(0.4),
        ),
      ),
      child: loading
          ? const SizedBox(
              width: 12, height: 12,
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                color: AppTheme.accent,
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.toll_outlined,
                  size: 13,
                  color: isLow ? AppTheme.error : AppTheme.accent,
                ),
                const SizedBox(width: 4),
                Text(
                  '$credits',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: isLow ? AppTheme.error : AppTheme.accent,
                  ),
                ),
              ],
            ),
    );
  }
}
