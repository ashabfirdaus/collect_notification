import 'package:collect_notification/services/routes.dart';
import 'package:flutter/material.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Remove initialization from main - let UI handle it to avoid double init
  // This prevents race conditions and ensures proper initialization flow

  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Collect Notification',
      initialRoute: '/',
      routes: AppRoutes.route,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.yellow.shade600),
        useMaterial3: true,
      ),
    );
  }
}
