import 'package:flutter/material.dart';

import '../../data/app_constants.dart';
import '../../theme/app_theme.dart';
import '../../widgets/letter_tile.dart';
import '../../widgets/practice_row.dart';
import '../../widgets/section_header.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onOpenScan,
    required this.onOpenLearn,
  });

  final VoidCallback onOpenScan;
  final VoidCallback onOpenLearn;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        const Text(
          AppConstants.appName,
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          AppConstants.tagline,
          style: TextStyle(fontSize: 15, color: AppColors.muted),
        ),
        const SizedBox(height: 24),
        _ScanHero(onPressed: onOpenScan),
        const SizedBox(height: 28),
        SectionHeader(
          title: 'Alphabet',
          actionLabel: 'See all',
          onAction: onOpenLearn,
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 64,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: AppConstants.alphabet.length,
            separatorBuilder: (context, index) => const SizedBox(width: 10),
            itemBuilder: (context, i) => SizedBox(
              width: 52,
              child: LetterTile(
                letter: AppConstants.alphabet[i],
                onTap: onOpenLearn,
              ),
            ),
          ),
        ),
        const SizedBox(height: 28),
        const SectionHeader(title: 'Practice'),
        const SizedBox(height: 4),
        const PracticeRow(
          icon: Icons.spellcheck,
          title: 'Build a word',
          subtitle: 'Spell words one sign at a time.',
          comingSoon: true,
        ),
        const Divider(height: 1, color: AppColors.line),
        const PracticeRow(
          icon: Icons.quiz_outlined,
          title: 'Quiz',
          subtitle: 'Check what you have learned.',
          comingSoon: true,
        ),
      ],
    );
  }
}

class _ScanHero extends StatelessWidget {
  const _ScanHero({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Scan a sign',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Point the camera at a hand sign and read the letter.',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: Color(0xFFD9DCF7),
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: onPressed,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.ink,
                  ),
                  child: const Text('Open camera'),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Transform.rotate(
            angle: 0.1,
            child: Container(
              width: 88,
              height: 88,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Text(
                'A',
                style: TextStyle(
                  fontSize: 56,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
