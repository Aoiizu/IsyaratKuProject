class AppConstants {
  // Change the name here and it updates everywhere in the app.
  static const String appName = 'IsyaratKu';
  static const String tagline = 'Read BISINDO letters with your camera.';

  // true  = demo mode: the app shows made-up letters, no server needed.
  // false = send camera frames to the Django server at [serverUrl].
  static const bool useMockServer = false;

  // Django server address.
  // Android emulator: http://10.0.2.2:8000
  // Real phone: http://<your PC IP on the same Wi-Fi>:8000
  static const String serverUrl = 'http://192.168.68.247:8000';

  // How often the camera sends a frame for recognition.
  static const Duration frameInterval = Duration(milliseconds: 800);

  // Below this confidence the app says "not sure" instead of a letter.
  static const double minConfidence = 0.5;

  // The 26 BISINDO letters A-Z.
  static final List<String> alphabet = List.generate(
    26,
    (i) => String.fromCharCode(65 + i),
  );
}
