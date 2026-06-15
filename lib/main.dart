import 'package:flutter/material.dart';
import 'state/garage_state.dart';
import 'theme/theme.dart';
import 'theme/theme_notifier.dart';
import 'views/garage_screen.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService().init();
  runApp(const ElotoApp());
}

class ElotoApp extends StatefulWidget {
  const ElotoApp({super.key});

  @override
  State<ElotoApp> createState() => _ElotoAppState();
}

class _ElotoAppState extends State<ElotoApp> {
  final GarageState _garageState = GarageState();

  @override
  void dispose() {
    _garageState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (context, themeMode, _) {
        return MaterialApp(
          title: 'Eloto',
          debugShowCheckedModeBanner: false,
          themeMode: themeMode,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          home: GarageScreen(state: _garageState),
        );
      },
    );
  }
}
