import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'app_shell.dart';
import '../../core/auth/auth_service.dart';
import '../../features/auth/login_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/search/search_screen.dart';
import '../../features/orders/order_tracker_screen.dart';
import '../../features/kitchen/kitchen_dashboard_screen.dart';
import '../../features/manager/manager_dashboard_screen.dart';
import '../../features/manager/financial_analytics_screen.dart';
import '../../features/landing/landing_page.dart';
import '../../features/offline/offline_screen.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
final GlobalKey<NavigatorState> _shellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'shell');

final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/login',
  refreshListenable: AuthService.instance,
  redirect: (context, state) {
    final loggedIn = AuthService.instance.isLoggedIn;
    final onLogin = state.matchedLocation == '/login';

    // Not logged in and trying to access a protected route → back to login
    if (!loggedIn && !onLogin) return '/login';

    // Already logged in and hitting the login page → send to their home
    if (loggedIn && onLogin) {
      return AuthService.instance.currentUser!.homeRoute;
    }

    return null; // no redirect needed
  },
  routes: [
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/landing',
      builder: (context, state) => const LandingPage(),
    ),
    GoRoute(
      path: '/offline',
      builder: (context, state) => OfflineScreen(
        onRetry: () {
          // Pop back or go to login
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/login');
          }
        },
      ),
    ),
    // ShellRoute wraps pages in responsive navigation shell (bottom nav on mobile, sidebar drawer on desktop)
    ShellRoute(
      navigatorKey: _shellNavigatorKey,
      builder: (context, state, child) {
        return AppShell(child: child);
      },
      routes: [
        GoRoute(
          path: '/home',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: SearchScreen(isHomeOnly: true),
          ),
        ),
        GoRoute(
          path: '/search',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: SearchScreen(isHomeOnly: false),
          ),
        ),
        GoRoute(
          path: '/orders',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: OrderTrackerScreen(),
          ),
        ),
        GoRoute(
          path: '/profile',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: ProfileScreen(),
          ),
        ),
        GoRoute(
          path: '/kitchen',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: KitchenDashboardScreen(),
          ),
        ),
        GoRoute(
          path: '/manager',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: ManagerDashboardScreen(),
          ),
        ),
        GoRoute(
          path: '/analytics',
          pageBuilder: (context, state) => const NoTransitionPage(
            child: FinancialAnalyticsScreen(),
          ),
        ),
      ],
    ),
  ],
);
