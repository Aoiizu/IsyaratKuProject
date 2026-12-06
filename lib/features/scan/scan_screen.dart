import 'package:flutter/material.dart';

import '../../data/app_constants.dart';
import '../../theme/app_theme.dart';
import '../../widgets/demo_chip.dart';
import '../../widgets/result_box.dart';
import '../../widgets/screen_header.dart';
import 'live_camera.dart';

/// Live camera screen: shows the letter the camera reads and how sure it is.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  LiveReading _reading = const LiveReading(status: 'Looking for a hand...');

  @override
  Widget build(BuildContext context) {
    final letter = _reading.letter;
    final percent = (_reading.confidence * 100).round();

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
                  title: 'Scan',
                  subtitle: 'Show a hand sign inside the box.',
                ),
              ),
              if (AppConstants.useMockServer) const DemoChip(),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: LiveCamera(
              onReading: (r) => setState(() => _reading = r),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(child: ResultBox(label: 'Letter', value: letter ?? '-')),
              const SizedBox(width: 12),
              Expanded(
                child: ResultBox(
                  label: 'Confidence',
                  value: letter == null ? '-' : '$percent%',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _reading.status,
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
