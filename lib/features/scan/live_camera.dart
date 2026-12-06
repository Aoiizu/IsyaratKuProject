import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../../data/app_constants.dart';
import '../../data/recognition_service.dart';
import '../../theme/app_theme.dart';

/// What the camera currently reads.
class LiveReading {
  const LiveReading({
    this.letter,
    this.confidence = 0,
    required this.status,
  });

  /// The recognized letter, or null when there is none to show.
  final String? letter;
  final double confidence;

  /// A short message such as "No hand found. Show your whole hand."
  final String status;
}

/// Live camera box. About every [AppConstants.frameInterval] it takes a photo,
/// sends it for recognition, and reports the result through [onReading].
/// A letter is reported only when the last 3 results agree, so it does not flicker.
/// Used by both the Scan tab and the Practice tab.
class LiveCamera extends StatefulWidget {
  const LiveCamera({super.key, required this.onReading});

  final ValueChanged<LiveReading> onReading;

  @override
  State<LiveCamera> createState() => _LiveCameraState();
}

class _LiveCameraState extends State<LiveCamera>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  CameraLensDirection _lens = CameraLensDirection.back;
  Timer? _timer;
  bool _starting = false;
  bool _busy = false;
  String? _error;

  final List<String?> _recent = [];
  String? _letter;
  double _confidence = 0;
  String _status = 'Looking for a hand...';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _startCamera();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _stopCamera();
    } else if (state == AppLifecycleState.resumed) {
      _startCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _pulse.dispose();
    _controller?.dispose();
    super.dispose();
  }

  void _report() {
    if (!mounted) return;
    widget.onReading(
      LiveReading(letter: _letter, confidence: _confidence, status: _status),
    );
  }

  void _setStatus(String message) {
    if (!mounted) return;
    setState(() => _status = message);
    _report();
  }

  Future<void> _startCamera() async {
    if (_starting || _controller != null) return;
    _starting = true;
    _error = null;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw CameraException('NoCamera', 'No camera found on this device.');
      }
      _cameras = cameras;
      final cam = cameras.firstWhere(
        (c) => c.lensDirection == _lens,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        cam,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();

      // The screen may have been closed while the camera was starting.
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _controller = controller);
      _timer = Timer.periodic(
        AppConstants.frameInterval,
        (_) => _captureAndRecognize(),
      );
    } on CameraException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.code == 'CameraAccessDenied'
              ? 'Camera permission is off. Allow the camera for this app in Settings, then try again.'
              : (e.description ?? 'Could not open the camera.');
        });
      }
    } finally {
      _starting = false;
    }
  }

  void _stopCamera() {
    _timer?.cancel();
    _timer = null;
    final c = _controller;
    if (c == null) return;
    _controller = null;
    _recent.clear();
    _letter = null;
    _confidence = 0;
    _status = 'Looking for a hand...';
    if (mounted) setState(() {});
    _report();
    // Dispose after the preview has left the screen.
    WidgetsBinding.instance.addPostFrameCallback((_) => c.dispose());
  }

  // White while the camera starts, yellow while looking for a sign,
  // green once a letter is recognized.
  Color get _boxColor {
    if (_controller == null) return Colors.white38;
    if (_letter != null) return const Color(0xFF2BB673);
    return AppColors.accent;
  }

  bool get _canSwitch =>
      _controller != null &&
      _cameras.any((c) => c.lensDirection == CameraLensDirection.back) &&
      _cameras.any((c) => c.lensDirection == CameraLensDirection.front);

  /// Switches between the back camera and the front (selfie) camera.
  Future<void> _switchCamera() async {
    if (_starting || _controller == null) return;
    _timer?.cancel();
    _timer = null;

    // Let a photo that is already being processed finish first.
    var waited = 0;
    while (_busy && waited < 40) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      waited++;
    }
    if (!mounted) return;

    final old = _controller;
    _recent.clear();
    setState(() {
      _lens = _lens == CameraLensDirection.back
          ? CameraLensDirection.front
          : CameraLensDirection.back;
      _controller = null;
      _letter = null;
      _confidence = 0;
      _status = 'Looking for a hand...';
    });
    _report();
    // Wait until the old preview has left the screen, then free the camera.
    await WidgetsBinding.instance.endOfFrame;
    await old?.dispose();
    if (mounted) await _startCamera();
  }

  Future<void> _captureAndRecognize() async {
    final c = _controller;
    if (_busy ||
        c == null ||
        !c.value.isInitialized ||
        c.value.isTakingPicture) {
      return;
    }
    _busy = true;
    try {
      final shot = await c.takePicture();
      final bytes = await shot.readAsBytes();
      try {
        await File(shot.path).delete();
      } catch (_) {}

      final result = await RecognitionService.predict(bytes);
      if (!mounted) return;
      _applyResult(result);
    } on RecognitionException catch (e) {
      _setStatus(e.message);
    } catch (e) {
      debugPrint('Scan error: $e');
      _setStatus('Error: $e');
    } finally {
      _busy = false;
    }
  }

  // Smoothing: only change the shown letter when the last 3 frames agree.
  void _applyResult(RecognitionResult r) {
    _recent.add(r.handFound ? r.letter : null);
    if (_recent.length > 4) _recent.removeAt(0);
    if (_recent.length < 3) return;

    final last3 = _recent.sublist(_recent.length - 3);
    setState(() {
      if (last3.every((l) => l == null)) {
        _letter = null;
        _confidence = 0;
        _status = 'No hand found. Show your whole hand.';
      } else if (last3[0] != null && last3.every((l) => l == last3[0])) {
        if (r.confidence < AppConstants.minConfidence) {
          _letter = null;
          _confidence = 0;
          _status = 'Not sure. Try a clearer view of the sign.';
        } else {
          _letter = last3[0];
          _confidence = r.confidence;
          _status = 'Read from the last 3 frames.';
        }
      }
    });
    _report();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        color: AppColors.ink,
        child: Stack(
          children: [
            Positioned.fill(child: _buildCameraArea()),
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (context, _) => CustomPaint(
                    painter: _ScanBoxPainter(
                      color: _boxColor,
                      t: _pulse.value,
                      showLine: _controller != null && _letter == null,
                    ),
                  ),
                ),
              ),
            ),
            if (_canSwitch)
              Positioned(
                bottom: 16,
                left: 0,
                right: 0,
                child: Center(
                  child: IconButton.filled(
                    onPressed: _switchCamera,
                    tooltip: 'Switch camera',
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: AppColors.ink,
                    ),
                    icon: const Icon(Icons.cameraswitch_outlined),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCameraArea() {
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.videocam_off_outlined,
                size: 40,
                color: Color(0xFF9EA3D6),
              ),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFC9CCEB), height: 1.4),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  setState(() => _error = null);
                  _startCamera();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.ink,
                ),
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    final c = _controller;
    if (c == null || !c.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accent),
      );
    }

    // previewSize is given in landscape, so width and height are swapped
    // to fill the portrait box without stretching the picture.
    final size = c.value.previewSize!;
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: size.height,
          height: size.width,
          child: CameraPreview(c),
        ),
      ),
    );
  }
}

/// Draws a rounded square in the middle of the camera. While a sign is being
/// looked for, a line sweeps up and down inside it.
class _ScanBoxPainter extends CustomPainter {
  const _ScanBoxPainter({
    required this.color,
    required this.t,
    required this.showLine,
  });

  final Color color;
  final double t;
  final bool showLine;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide * 0.72;
    final rect = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: side,
      height: side,
    );
    final box = RRect.fromRectAndRadius(rect, const Radius.circular(22));
    canvas.drawRRect(
      box,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );

    if (showLine) {
      final y = rect.top + 14 + (rect.height - 28) * t;
      canvas.drawLine(
        Offset(rect.left + 14, y),
        Offset(rect.right - 14, y),
        Paint()
          ..color = color
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ScanBoxPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.t != t ||
      oldDelegate.showLine != showLine;
}
