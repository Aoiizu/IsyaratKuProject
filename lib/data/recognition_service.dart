import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'app_constants.dart';

/// What the server sends back for one camera frame.
class RecognitionResult {
  const RecognitionResult({
    required this.handFound,
    this.letter,
    this.confidence = 0,
    this.box,
  });

  final bool handFound;
  final String? letter;
  final double confidence;

  /// Where the hand is in the picture, as fractions from 0 to 1:
  /// [left, top, right, bottom]. Null when the server did not send one.
  final List<double>? box;
}

class RecognitionException implements Exception {
  RecognitionException(this.message);
  final String message;
}

/// Sends one JPEG frame to the Django server and returns the letter.
///
/// Expected server reply (POST {serverUrl}/predict/, form field "image"):
///   {"hand_found": true,  "letter": "A", "confidence": 0.93, "box": [0.2, 0.3, 0.8, 0.9]}
///   {"hand_found": false}
class RecognitionService {
  static final Random _random = Random();
  static String? _mockLetter;
  static int _mockCount = 0;
  static double _mockX = 0.5;
  static double _mockY = 0.5;

  static Future<RecognitionResult> predict(Uint8List jpegBytes) {
    return AppConstants.useMockServer ? _mock() : _callServer(jpegBytes);
  }

  // Demo mode: pretends the user holds one sign for a few frames, then
  // switches to another, and sometimes loses the hand.
  static Future<RecognitionResult> _mock() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _mockCount++;
    if (_mockLetter == null || _mockCount % 8 == 0) {
      _mockLetter =
          AppConstants.alphabet[_random.nextInt(AppConstants.alphabet.length)];
    }
    if (_random.nextInt(8) == 0) {
      return const RecognitionResult(handFound: false);
    }
    // Pretend the hand drifts around the picture.
    _mockX = (_mockX + (_random.nextDouble() - 0.5) * 0.2).clamp(0.3, 0.7);
    _mockY = (_mockY + (_random.nextDouble() - 0.5) * 0.2).clamp(0.35, 0.65);
    return RecognitionResult(
      handFound: true,
      letter: _mockLetter,
      confidence: 0.7 + _random.nextDouble() * 0.29,
      box: [_mockX - 0.25, _mockY - 0.28, _mockX + 0.25, _mockY + 0.28],
    );
  }

  static Future<RecognitionResult> _callServer(Uint8List jpegBytes) async {
    final uri = Uri.parse('${AppConstants.serverUrl}/predict/');
    final request = http.MultipartRequest('POST', uri)
      ..files.add(
        http.MultipartFile.fromBytes('image', jpegBytes, filename: 'frame.jpg'),
      );

    try {
      final streamed = await request.send().timeout(const Duration(seconds: 8));
      final response = await http.Response.fromStream(streamed);
      if (response.statusCode != 200) {
        throw RecognitionException('Server error (${response.statusCode}).');
      }
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (data['hand_found'] != true) {
        return const RecognitionResult(handFound: false);
      }
      final rawBox = data['box'] as List<dynamic>?;
      return RecognitionResult(
        handFound: true,
        letter: data['letter'] as String,
        confidence: (data['confidence'] as num).toDouble(),
        box: rawBox?.map((e) => (e as num).toDouble()).toList(),
      );
    } on RecognitionException {
      rethrow;
    } catch (_) {
      throw RecognitionException(
        'Could not reach the server. Check the address and the Wi-Fi.',
      );
    }
  }
}
