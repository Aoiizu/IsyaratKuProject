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
  });

  final bool handFound;
  final String? letter;
  final double confidence;
}

class RecognitionException implements Exception {
  RecognitionException(this.message);
  final String message;
}

/// Sends one JPEG frame to the Django server and returns the letter.
///
/// Expected server reply (POST {serverUrl}/predict/, form field "image"):
///   {"hand_found": true,  "letter": "A", "confidence": 0.93}
///   {"hand_found": false}
class RecognitionService {
  static final Random _random = Random();
  static String? _mockLetter;
  static int _mockCount = 0;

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
    return RecognitionResult(
      handFound: true,
      letter: _mockLetter,
      confidence: 0.7 + _random.nextDouble() * 0.29,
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
      return RecognitionResult(
        handFound: true,
        letter: data['letter'] as String,
        confidence: (data['confidence'] as num).toDouble(),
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
