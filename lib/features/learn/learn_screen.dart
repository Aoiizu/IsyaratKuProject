import 'package:flutter/material.dart';

import '../../data/app_constants.dart';
import '../../theme/app_theme.dart';
import '../../widgets/letter_photo.dart';
import '../../widgets/screen_header.dart';
import 'chart_screen.dart';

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
            LetterPhoto(
              letter: letter,
              size: 240,
              radius: 20,
              fallbackFontSize: 96,
            ),
            const SizedBox(height: 12),
            Text(
              'Letter $letter',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: ScreenHeader(
                  title: 'Learn',
                  subtitle: 'The 26 letters of the BISINDO alphabet.',
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: TextButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ChartScreen(),
                    ),
                  ),
                  icon: const Icon(Icons.zoom_out_map, size: 18),
                  label: const Text('Full chart'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.only(bottom: 20),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
              ),
              itemCount: AppConstants.alphabet.length,
              itemBuilder: (context, i) {
                final letter = AppConstants.alphabet[i];
                return Material(
                  color: AppColors.surface,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: AppColors.line),
                  ),
                  child: InkWell(
                    onTap: () => _showLetter(context, letter),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        LetterPhoto(
                          letter: letter,
                          radius: 0,
                          fallbackFontSize: 40,
                        ),
                        Positioned(
                          left: 8,
                          bottom: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.ink,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              letter,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
