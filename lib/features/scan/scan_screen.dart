import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../../data/app_constants.dart';
import '../../data/recognition_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/screen_header.dart';

/// Live camera screen. While this tab is open, the app takes a photo about
/// every [AppConstants.frameInterval], sends it for recognition, and shows a
/// letter once the last 3 results agree.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key, required this.active});

  /// True only while the Scan tab is the one on screen.
  final bool active;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with WidgetsBindingObserver {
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
    if (widget.active) _startCamera();
  }

  @override
  void didUpdateWidget(covariant ScanScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _startCamera();
    } else if (!widget.active && oldWidget.active) {
      _stopCamera();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _stopCamera();
    } else if (state == AppLifecycleState.resumed && widget.active) {
      _startCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _controller?.dispose();
    super.dispose();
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

      // The user may have left the tab while the camera was starting.
      if (!mounted || !widget.active) {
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
    if (mounted) {
      setState(() {
        _letter = null;
        _confidence = 0;
        _status = 'Looking for a hand...';
      });
    }
    // Dispose after the preview has left the screen.
    WidgetsBinding.instance.addPostFrameCallback((_) => c.dispose());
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
    // Wait until the old preview has left the screen, then free the camera.
    await WidgetsBinding.instance.endOfFrame;
    await old?.dispose();
    if (mounted && widget.active) await _startCamera();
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
      if (mounted) setState(() => _status = e.message);
    } catch (e) {
      debugPrint('Scan error: $e');
      if (mounted) setState(() => _status = 'Error: $e');
    } finally {
      _busy = false;
    }
  }

  // Smoothing: only change the shown letter when the last 3 frames agree,
  // so the screen does not flicker.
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
  }

  @override
  Widget build(BuildContext context) {
    final percent = (_confidence * 100).round();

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
                  subtitle: 'Show a hand sign to the camera.',
                ),
              ),
              if (AppConstants.useMockServer) const _DemoChip(),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Container(
                color: AppColors.ink,
                child: Stack(
                  children: [
                    Positioned.fill(child: _buildCameraArea()),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(painter: _CornerPainter()),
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
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _ResultBox(label: 'Letter', value: _letter ?? '-'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ResultBox(
                  label: 'Confidence',
                  value: _letter == null ? '-' : '$percent%',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _status,
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
        ],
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

class _DemoChip extends StatelessWidget {
  const _DemoChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Text(
        'Demo mode',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

class _ResultBox extends StatelessWidget {
  const _ResultBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// Draws the four corner brackets of the viewfinder.
class _CornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = AppColors.accent
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const m = 18.0;
    const l = 34.0;
    final w = size.width;
    final h = size.height;

    canvas.drawLine(const Offset(m, m), const Offset(m + l, m), p);
    canvas.drawLine(const Offset(m, m), const Offset(m, m + l), p);

    canvas.drawLine(Offset(w - m, m), Offset(w - m - l, m), p);
    canvas.drawLine(Offset(w - m, m), Offset(w - m, m + l), p);

    canvas.drawLine(Offset(m, h - m), Offset(m + l, h - m), p);
    canvas.drawLine(Offset(m, h - m), Offset(m, h - m - l), p);

    canvas.drawLine(Offset(w - m, h - m), Offset(w - m - l, h - m), p);
    canvas.drawLine(Offset(w - m, h - m), Offset(w - m, h - m - l), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
