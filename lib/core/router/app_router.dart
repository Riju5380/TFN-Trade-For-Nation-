/// Declarative application router for TFN (Trade For Nation).
///
/// ARCHITECTURE DECISION: WHY WE USE [StatefulShellRoute.indexedStack] INSTEAD OF
/// A SINGLE ROUTE + MANUAL INDEXEDSTACK:
///
/// 1. Independent Navigation Stacks:
///    Each of the 5 bottom-nav tabs (/home, /forex, /market, /courses, /news) gets its
///    own [StatefulShellBranch] with a distinct URL path. Later, when tabs introduce nested
///    sub-screens (e.g., Market -> Stock Detail or Courses -> Course Detail -> Module),
///    each tab maintains its own independent back-stack. Pressing back stays within
///    the active tab's history rather than jumping across different tab histories.
///
/// 2. Automatic State Preservation:
///    Off-screen tabs remain alive in the background, preserving scroll positions and
///    transient UI state when users switch back and forth between tabs.
///
/// 3. Single Source of Truth:
///    [StatefulNavigationShell.currentIndex] managed directly by [GoRouter] serves as the
///    single source of truth for active tab selection. This avoids duplicate state in
///    Riverpod providers that could get out of sync with browser/app navigation.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../widgets/coming_soon_screen.dart';
import '../../features/auth/models/otp_purpose_model.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/otp_screen.dart';
import '../../features/auth/screens/reset_password_screen.dart';
import '../../features/auth/screens/signup_screen.dart';
import '../../features/courses/screens/courses_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/news/models/news_model.dart';
import '../../features/news/screens/news_detail_screen.dart';
import '../../features/news/screens/news_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/shell/screens/main_shell_screen.dart';
import '../../features/trading/models/instrument_model.dart';
import '../../features/trading/screens/forex/forex_detail_screen.dart';
import '../../features/trading/screens/forex/forex_screen.dart';
import '../../features/trading/screens/market/market_screen.dart';
import '../../features/wallet/screens/wallet_screen.dart';

/// Private navigator key for root navigator routes (top-level screens outside shell).
final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Central [GoRouter] configuration instance for the TFN app.
///
/// Configures stateful shell branching for the 5 main bottom tabs and top-level
/// routes for Auth (Login, Signup, OTP, Forgot Password, Reset Password), Wallet, and Profile.
final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/home',
  routes: <RouteBase>[
    // Stateful shell route for the 5 bottom navigation tabs.
    StatefulShellRoute.indexedStack(
      builder: (BuildContext context, GoRouterState state, StatefulNavigationShell navigationShell) {
        return MainShellScreen(navigationShell: navigationShell);
      },
      branches: <StatefulShellBranch>[
        // Branch 0: Home tab
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/home',
              builder: (BuildContext context, GoRouterState state) {
                return const HomeScreen();
              },
            ),
          ],
        ),

        // Branch 1: Forex tab
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/forex',
              builder: (BuildContext context, GoRouterState state) {
                return const ForexScreen();
              },
              routes: <RouteBase>[
                GoRoute(
                  path: 'detail',
                  builder: (BuildContext context, GoRouterState state) {
                    final instrument = state.extra as Instrument?;
                    if (instrument == null) {
                      return const Scaffold(
                        body: Center(child: Text('Instrument details not found')),
                      );
                    }
                    return ForexDetailScreen(instrument: instrument);
                  },
                ),
              ],
            ),
          ],
        ),

        // Branch 2: Market tab
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/market',
              builder: (BuildContext context, GoRouterState state) {
                return const MarketScreen();
              },
            ),
          ],
        ),

        // Branch 3: Courses tab
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/courses',
              builder: (BuildContext context, GoRouterState state) {
                return const CoursesScreen();
              },
            ),
          ],
        ),

        // Branch 4: News tab
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/news',
              builder: (BuildContext context, GoRouterState state) {
                return const NewsScreen();
              },
              routes: <RouteBase>[
                GoRoute(
                  path: 'detail',
                  builder: (BuildContext context, GoRouterState state) {
                    final news = state.extra as News?;
                    if (news == null) {
                      return const Scaffold(
                        body: Center(child: Text('News details not found')),
                      );
                    }
                    return NewsDetailScreen(news: news);
                  },
                ),
              ],
            ),
          ],
        ),
      ],
    ),

    // Top-level Auth routes (outside shell)
    GoRoute(
      path: '/login',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (BuildContext context, GoRouterState state) {
        return const LoginScreen();
      },
    ),
    GoRoute(
      path: '/signup',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (BuildContext context, GoRouterState state) {
        return const SignupScreen();
      },
    ),
    GoRoute(
      path: '/otp',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (BuildContext context, GoRouterState state) {
        final purpose = state.extra as OtpPurpose? ?? OtpPurpose.signup;
        return OtpScreen(purpose: purpose);
      },
    ),
    GoRoute(
      path: '/forgot-password',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (BuildContext context, GoRouterState state) {
        return const ForgotPasswordScreen();
      },
    ),
    GoRoute(
      path: '/reset-password',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (BuildContext context, GoRouterState state) {
        return const ResetPasswordScreen();
      },
    ),

    // Top-level routes outside the shell navigation structure
    GoRoute(
      path: '/wallet',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (BuildContext context, GoRouterState state) {
        return const WalletScreen();
      },
    ),
    GoRoute(
      path: '/profile',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (BuildContext context, GoRouterState state) {
        return const ProfileScreen();
      },
    ),

    // Top-level placeholder routes pending requirements finalization after client discussion.
    // Do not build out real features for these until product decisions are locked in.
    GoRoute(
      path: '/live-calls',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (BuildContext context, GoRouterState state) {
        return const ComingSoonScreen(title: 'Live Calls');
      },
    ),
    GoRoute(
      path: '/ipos',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (BuildContext context, GoRouterState state) {
        return const ComingSoonScreen(title: 'IPOs');
      },
    ),
    GoRoute(
      path: '/community-chat',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (BuildContext context, GoRouterState state) {
        return const ComingSoonScreen(title: 'Community Chat');
      },
    ),
    GoRoute(
      path: '/certifications',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (BuildContext context, GoRouterState state) {
        return const ComingSoonScreen(title: 'Certifications');
      },
    ),
  ],
);
