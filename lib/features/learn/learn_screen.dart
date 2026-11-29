import 'package:flutter/material.dart';

import '../../data/app_constants.dart';
import '../../theme/app_theme.dart';
import '../../widgets/letter_tile.dart';
import '../../widgets/screen_header.dart';

class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  void _showLetter(BuildContext context, String letter) {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              letter,
              style: const TextStyle(
                fontSize: 72,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Letter $letter',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'A reference photo of this sign will go here.',
              style: TextStyle(color: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ScreenHeader(
            title: 'Learn',
            subtitle: 'The 26 letters of the BISINDO alphabet.',
          ),
          const SizedBox(height: 20),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.only(bottom: 20),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
              ),
              itemCount: AppConstants.alphabet.length,
              itemBuilder: (context, i) {
                final letter = AppConstants.alphabet[i];
                return LetterTile(
                  letter: letter,
                  fontSize: 28,
                  onTap: () => _showLetter(context, letter),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
