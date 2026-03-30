import 'package:flutter/material.dart';
import '../main.dart';

class OptionPill extends StatelessWidget {
  final String label;
  final bool   selected;
  final VoidCallback onTap;

  const OptionPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.accent.withOpacity(0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppTheme.accent : AppTheme.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: selected ? AppTheme.accent : AppTheme.muted,
            fontWeight:
                selected ? FontWeight.w500 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
