import 'package:flutter/material.dart';
import 'core/auth/auth_service.dart';
import 'core/navigation/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/splash/splash_screen.dart';
import 'core/database/dish_repository.dart';
import 'core/database/order_repository.dart';
import 'core/database/user_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize HTTP-based repositories
  await UserRepository.instance.init();
  await DishRepository.instance.init();
  await OrderRepository.instance.init();
  
  await AuthService.instance.init(); // restore saved session
  runApp(const CaferioApp());
}

class CaferioApp extends StatefulWidget {
  const CaferioApp({super.key});

  @override
  State<CaferioApp> createState() => _CaferioAppState();
}

class _CaferioAppState extends State<CaferioApp> {
  bool _showSplash = true;

  void _onSplashFinished() {
    if (mounted) {
      setState(() => _showSplash = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_showSplash) {
      return MaterialApp(
        title: 'Caferio',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: SplashScreen(onFinished: _onSplashFinished),
      );
    }

    return MaterialApp.router(
      title: 'Caferio',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: appRouter,
    );
  }
}
