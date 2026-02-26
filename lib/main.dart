import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'app.dart';
import 'services/auth_service.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kIsWeb) {
    // Firebase Pigeon channel doesn't exist on web; app is built for Android/iOS.
    runApp(const _WebUnsupportedApp());
    return;
  }

  // Let the native engine register plugins before calling Firebase (avoids channel-error).
  await Future.delayed(const Duration(milliseconds: 100));

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await NotificationService.init();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AuthService(),
      child: const CareMateApp(),
    ),
  );
}

/// Shown when the app is run on web (Firebase is not configured for web).
class _WebUnsupportedApp extends StatelessWidget {
  const _WebUnsupportedApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Text(
              'CareMate is built for Android and iOS. Please run the app on a device or emulator.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
      ),
    );
  }
}
