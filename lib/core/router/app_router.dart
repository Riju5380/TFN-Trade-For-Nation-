/// Declarative application router for TFN (Trade For Nation).
///
/// ARCHITECTURE DECISION: WHY WE USE [StatefulShellRoute.indexedStack] INSTEAD OF
/// A SINGLE ROUTE + MANUAL INDEXEDSTACK:
///
/// 1. Independent Navigation Stacks:
///    Each of the 5 bottom-nav tabs (/home, /community-chat, /market, /courses, /news) gets
///    its own [StatefulShellBranch] with a distinct URL path. Later, when tabs introduce nested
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
import '../../features/community_chat/screens/chat_feed_screen.dart';
import '../../features/courses/models/course_model.dart';
import '../../features/courses/screens/certifications_screen.dart';
import '../../features/courses/screens/course_detail_screen.dart';
import '../../features/courses/screens/courses_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/live_calls/screens/live_calls_screen.dart';
import '../../features/news/models/news_model.dart';
import '../../features/news/screens/news_detail_screen.dart';
import '../../features/news/screens/news_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/shell/screens/main_shell_screen.dart';
import '../../features/trading/models/instrument_model.dart';
import '../../features/trading/screens/market/instrument_detail_screen.dart';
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

        // Branch 1: Community Chat tab (bottom nav label: "Chat")
        //
        // Single global chat feed per REQUIREMENTS.md §3 — ChatFeedScreen has
        // no own AppBar, since the shell's DynamicTopBar already renders above it.
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/community-chat',
              builder: (BuildContext context, GoRouterState state) {
                return const ChatFeedScreen();
              },
            ),
          ],
        ),

        // Branch 2: Market tab
        //
        // Hosts MarketScreen — the internal search bar + pinned Orders/
        // Portfolio buttons + swipeable Watchlist/Futures/Options/Commodity
        // tab selector (REQUIREMENTS.md §2b). Equity, Forex, and IPOs were
        // removed from scope (REQUIREMENTS.md §2's removal note).
        StatefulShellBranch(
          routes: <RouteBase>[
            GoRoute(
              path: '/market',
              builder: (BuildContext context, GoRouterState state) {
                return const MarketScreen();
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
                    return InstrumentDetailScreen(instrument: instrument);
                  },
                ),
              ],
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
              routes: <RouteBase>[
                GoRoute(
                  path: 'detail',
                  builder: (BuildContext context, GoRouterState state) {
                    final course = state.extra as Course?;
                    if (course == null) {
                      return const Scaffold(
                        body: Center(child: Text('Course details not found')),
                      );
                    }
                    return CourseDetailScreen(course: course);
                  },
                ),
              ],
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

    // Live Calls — now fully scoped per REQUIREMENTS.md §5a, no longer a
    // ComingSoonScreen placeholder.
    GoRoute(
      path: '/live-calls',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (BuildContext context, GoRouterState state) {
        return const LiveCallsScreen();
      },
    ),

    // Top-level placeholder routes pending requirements finalization after client discussion.
    // Do not build out real features for these until product decisions are locked in.
    //
    // NOTE: IPOs no longer has a standalone route here — it's now the Market
    // tab's IPOs sub-tab (REQUIREMENTS.md §2a/§2b), reached via
    // marketTabRequestProvider (see Home's IPOs quick action).
    // Market tab's pinned "Orders" button (REQUIREMENTS.md §2b). Whether
    // this should combine Order Book + Position Book into one screen, or
    // stay as two separate destinations, is an open question pending client
    // confirmation — placeholder until that's resolved.
    GoRoute(
      path: '/orders',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (BuildContext context, GoRouterState state) {
        return const ComingSoonScreen(title: 'Orders');
      },
    ),
    // Market tab's pinned "Portfolio" button (REQUIREMENTS.md §2b).
    GoRoute(
      path: '/portfolio',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (BuildContext context, GoRouterState state) {
        return const ComingSoonScreen(title: 'Portfolio');
      },
    ),
    // Certifications — now fully scoped, no longer a ComingSoonScreen
    // placeholder. Lists every course whose certificate has been admin-approved.
    GoRoute(
      path: '/certifications',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (BuildContext context, GoRouterState state) {
        return const CertificationsScreen();
      },
    ),
    // Notification inbox is not yet built — the top bar's Notification icon
    // (all tabs except Market) opens this placeholder in the meantime.
    GoRoute(
      path: '/notifications',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (BuildContext context, GoRouterState state) {
        return const ComingSoonScreen(title: 'Notifications');
      },
    ),
  ],
);
