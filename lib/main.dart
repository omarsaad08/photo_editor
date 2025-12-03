import 'package:flutter/material.dart';
import 'package:photo_editor/appRouter.dart';
import 'data/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize auth service
  final authService = AuthService();
  await authService.init();

  runApp(MainApp(appRouter: AppRouter()));
}

class MainApp extends StatelessWidget {
  final AppRouter appRouter;
  const MainApp({super.key, required this.appRouter});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
  fontFamily: "Quicksand",
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF009688),
    brightness: Brightness.light,
  ),
  useMaterial3: true,
),

        initialRoute: "home",
        onGenerateRoute: appRouter.generateRoute,
      );
  }
}
