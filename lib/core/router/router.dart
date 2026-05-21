import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/session_service.dart';
import '../../features/transaction/presentation/pages/splash_page.dart';
import '../../features/transaction/presentation/pages/login_page.dart';
import '../../features/transaction/presentation/pages/dashboard_page.dart';
import '../../features/transaction/presentation/pages/budgets_page.dart';
import '../../features/transaction/presentation/pages/transaction_history_page.dart';
import '../../features/transaction/presentation/pages/transaction_detail_page.dart';
import '../../features/transaction/presentation/widgets/responsive_scaffold.dart';

class AppRouter {
  static final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();
  static final GlobalKey<NavigatorState> shellNavigatorKey = GlobalKey<NavigatorState>();

  static GoRouter createRouter(SessionService sessionService) {
    return GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: '/splash',
      refreshListenable: sessionService,
      redirect: (BuildContext context, GoRouterState state) {
        final isAuth = sessionService.isAuthenticated;
        final onLogin = state.matchedLocation == '/login';
        final onSplash = state.matchedLocation == '/splash';

        if (onSplash) return null;

        if (!isAuth) {
          if (!onLogin) {
            sessionService.setRedirectPath(state.matchedLocation);
            return '/login';
          }
        } else {
          if (onLogin) {
            final targetPath = sessionService.redirectPath ?? '/';
            sessionService.setRedirectPath(null);
            return targetPath;
          }
        }

        return null;
      },
      routes: [
        GoRoute(
          path: '/splash',
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) => const SplashPage(),
        ),

        GoRoute(
          path: '/login',
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) => const LoginPage(),
        ),

        StatefulShellRoute.indexedStack(
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state, navigationShell) {
            return ResponsiveScaffold(navigationShell: navigationShell);
          },
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/',
                  builder: (context, state) => const DashboardPage(),
                ),
              ],
            ),

            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/budgets',
                  builder: (context, state) => const BudgetsPage(),
                ),
              ],
            ),
          ],
        ),

        GoRoute(
          path: '/transactions',
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) => const TransactionHistoryPage(),
        ),

        GoRoute(
          path: '/transactions/:id',
          parentNavigatorKey: rootNavigatorKey,
          builder: (context, state) {
            final txId = state.pathParameters['id'] ?? '';
            return TransactionDetailPage(transactionId: txId);
          },
        ),
      ],
    );
  }
}
