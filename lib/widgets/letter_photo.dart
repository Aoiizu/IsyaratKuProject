import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Shows the reference photo assets/letters/<LETTER>.jpg.
/// If the photo is not in the project yet, it shows the big letter instead,
/// so the app never crashes while photos are missing.
class LetterPhoto extends StatelessWidget {
  const LetterPhoto({
    super.key,
    required this.letter,
    this.size,
    this.radius = 16,
    this.fallbackFontSize = 48,
  });

  final String letter;

  /// Square size. Leave null to fill the space the parent gives.
  final double? size;
  final double radius;
  final double fallbackFontSize;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      'assets/letters/$letter.jpg',
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => Container(
        color: AppColors.primarySoft,
        alignment: Alignment.center,
        child: Text(
          letter,
          style: TextStyle(
            fontSize: fallbackFontSize,
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
      ),
    );

    final box = size == null
        ? SizedBox.expand(child: image)
        : SizedBox(width: size, height: size, child: image);

    return ClipRRect(borderRadius: BorderRadius.circular(radius), child: box);
  }
}
