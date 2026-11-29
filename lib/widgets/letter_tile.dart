import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A square tile showing one letter. Used in the home strip and the Learn grid.
class LetterTile extends StatelessWidget {
  const LetterTile({
    super.key,
    required this.letter,
    this.onTap,
    this.fontSize = 24,
  });

  final String letter;
  final VoidCallback? onTap;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        onTap: onTap,
        child: Center(
          child: Text(
            letter,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}
