import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/app_constants.dart';
import 'features/shell/main_shell.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The camera screen is built for portrait.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const IsyaratKuApp());
}

class IsyaratKuApp extends StatelessWidget {
  const IsyaratKuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const MainShell(),
    );
  }
}
