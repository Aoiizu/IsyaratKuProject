import 'dart:math';

import 'package:flutter/material.dart';

import '../../data/app_constants.dart';
import '../../data/practice_words.dart';
import '../../theme/app_theme.dart';
import '../../widgets/demo_chip.dart';
import '../../widgets/letter_photo.dart';
import '../../widgets/screen_header.dart';
import '../scan/live_camera.dart';

/// Picks a random word and asks the user to spell it, one sign at a time.
class PracticeScreen extends StatefulWidget {
  const PracticeScreen({super.key});

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  final Random _random = Random();
  late String _word;
  int _index = 0;

  // The letter that was just accepted. The next letter is only accepted after
  // the camera reading changes, so one long sign is not counted twice.
  String? _lastAccepted;
  String _hint = 'Show the highlighted letter.';

  bool get _done => _index >= _word.length;

  @override
  void initState() {
    super.initState();
    _word = _pickWord(null);
  }

  String _pickWord(String? avoid) {
    final words = PracticeWords.words;
    String next;
    do {
      next = words[_random.nextInt(words.length)];
    } while (next == avoid && words.length > 1);
    return next;
  }

  void _newWord() {
    setState(() {
      _word = _pickWord(_word);
      _index = 0;
      _lastAccepted = null;
      _hint = 'Show the highlighted letter.';
    });
  }

  void _onReading(LiveReading r) {
    if (_done) return;
    final target = _word[_index];

    if (_lastAccepted != null) {
      if (r.letter == _lastAccepted) {
        if (target == _lastAccepted) {
          setState(() {
            _hint = 'Same letter again. Lower your hand, then show it again.';
          });
        }
        return;
      }
      _lastAccepted = null;
    }

    if (r.letter == null) {
      setState(() => _hint = r.status);
      return;
    }

    if (r.letter == target) {
      final finished = _index + 1 >= _word.length;
      setState(() {
        _index++;
        _lastAccepted = target;
        _hint = finished ? 'Well done! You spelled $_word.' : 'Correct! Next letter.';
      });
    } else {
      setState(() => _hint = 'I see ${r.letter}. Show $target.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: ScreenHeader(
                  title: 'Practice',
                  subtitle: 'Spell the word with your hands.',
                ),
              ),
              if (AppConstants.useMockServer) const DemoChip(),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < _word.length; i++)
                      _LetterBox(
                        letter: _word[i],
                        state: i < _index
                            ? _BoxState.done
                            : (i == _index ? _BoxState.current : _BoxState.pending),
                      ),
                  ],
                ),
              ),
              if (!_done) ...[
                const SizedBox(width: 12),
                LetterPhoto(
                  letter: _word[_index],
                  size: 88,
                  radius: 14,
                  fallbackFontSize: 32,
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Expanded(child: LiveCamera(onReading: _onReading)),
          const SizedBox(height: 12),
          Text(
            _hint,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (_done)
                FilledButton(
                  onPressed: _newWord,
                  child: const Text('Next word'),
                )
              else
                TextButton(
                  onPressed: _newWord,
                  child: const Text('New word'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _BoxState { done, current, pending }

class _LetterBox extends StatelessWidget {
  const _LetterBox({required this.letter, required this.state});

  final String letter;
  final _BoxState state;

  @override
  Widget build(BuildContext context) {
    final done = state == _BoxState.done;
    final current = state == _BoxState.current;
    final Color bg =
        done ? AppColors.primary : (current ? AppColors.accent : AppColors.surface);
    final Color fg =
        done ? Colors.white : (current ? AppColors.ink : AppColors.muted);
    final Color border =
        done ? AppColors.primary : (current ? AppColors.accent : AppColors.line);

    return Container(
      width: 40,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Text(
        letter,
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }
}
