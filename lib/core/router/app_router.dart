/// Declarative application router for TFN (Trade For Nation).
///
/// ARCHITECTURE DECISION: WHY WE USE [StatefulShellRoute.indexedStack] INSTEAD OF
/// A SINGLE ROUTE + MANUAL INDEXEDSTACK:
///
/// 1. Independent Navigation Stacks:
///    Each of the 4 bottom-nav tabs (/home, /community-chat, /courses, /news) gets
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
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../widgets/coming_soon_screen.dart';
import '../../features/auth/models/otp_screen_args_model.dart';
import '../../features/auth/models/reset_password_args_model.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/screens/forgot_password_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/otp_screen.dart';
import '../../features/auth/screens/reset_password_screen.dart';
import '../../features/auth/screens/signup_screen.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/community_chat/screens/chat_feed_screen.dart';
import '../../features/courses/models/course_content_args.dart';
import '../../features/courses/screens/certifications_screen.dart';
import '../../features/courses/screens/course_detail_screen.dart';
import '../../features/courses/screens/courses_screen.dart';
import '../../features/courses/screens/document_viewer_screen.dart';
import '../../features/courses/screens/exam_screen.dart';
import '../../features/courses/screens/video_player_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/live_calls/screens/live_calls_screen.dart';
import '../../features/news/models/news_model.dart';
import '../../features/news/screens/news_detail_screen.dart';
import '../../features/news/screens/news_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/shell/screens/main_shell_screen.dart';
import '../../features/support/screens/contact_support_form_screen.dart';
import '../../features/support/screens/ticket_detail_screen.dart';
import '../../features/support/screens/ticket_list_screen.dart';
import '../../features/trading/models/instrument_model.dart';
import '../../features/trading/screens/market/futures_contracts_screen.dart';
import '../../features/trading/screens/market/instrument_chart_screen.dart';
import '../../features/trading/screens/market/instrument_detail_screen.dart';
import '../../features/legal/legal_content.dart';
import '../../features/notes/screens/my_notes_screen.dart';
import '../../features/legal/screens/legal_document_screen.dart';
import '../../features/trading/screens/market/market_screen.dart';
import '../../features/trading/screens/orders_screen.dart';
import '../../features/trading/screens/portfolio_screen.dart';
import '../../features/trading/screens/trades_screen.dart';
import '../../features/wallet/screens/paper_wallet_screen.dart';
import '../../features/wallet/screens/paper_trading_subscribe_screen.dart';
import '../../features/wallet/screens/wallet_screen.dart';
import '../../features/wallet/widgets/paper_trading_gate.dart';

/// Private navigator key for root navigator routes (top-level screens outside shell).
final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Routes reachable without being logged in.
const _publicRoutes = [
  '/splash',
  '/login',
  '/signup',
  '/otp',
  '/forgot-password',
  '/reset-password',
  // The "Contact support" entry point on Login/Signup posts to the guest
  // ticket endpoint (§5.34) and must stay reachable before login —
  // REQUIREMENTS.md §10. '/support' and '/support/:id' are NOT public: a
  // ticket list/detail is only meaningful for a signed-in user.
  '/support/new',
  // The Terms & Conditions page is linked from the Login/Signup checkbox,
  // so it has to open before login too.
  '/terms',
];

/// Bridges Riverpod's [authProvider] to `go_router`'s `refreshListenable`,
/// so a login/logout re-evaluates every route's `redirect` immediately
/// instead of only on the next navigation attempt.
class _GoRouterRefreshNotifier extends ChangeNotifier {
  /// Constructs a [_GoRouterRefreshNotifier] that notifies on every
  /// [authProvider] change.
  _GoRouterRefreshNotifier(Ref ref) {
    ref.listen(authProvider, (previous, next) {
      if (previous?.status != next.status) notifyListeners();
    });
  }
}

/// Provider exposing the app's [GoRouter], gated on [authProvider]'s session
/// state — see the `redirect` callback below.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: _GoRouterRefreshNotifier(ref),
    redirect: (BuildContext context, GoRouterState state) {
      final authState = ref.read(authProvider);
      final isPublicRoute = _publicRoutes.contains(state.matchedLocation);

      if (authState.status == AuthStatus.unknown) {
        return state.matchedLocation == '/splash' ? null : '/splash';
      }
      // Status has resolved — never leave the app sitting on the splash
      // screen once we know which way to send it.
      if (state.matchedLocation == '/splash') {
        return authState.status == AuthStatus.authenticated
            ? '/home'
            : '/login';
      }
      if (authState.status == AuthStatus.unauthenticated && !isPublicRoute) {
        return '/login';
      }
      if (authState.status == AuthStatus.authenticated &&
          (state.matchedLocation == '/login' ||
              state.matchedLocation == '/signup')) {
        return '/home';
      }
      return null;
    },
    routes: _routes,
  );
});

/// Route table for the TFN app — configures stateful shell branching for the
/// 5 main bottom tabs and top-level routes for Auth (Login, Signup, OTP,
/// Forgot Password, Reset Password), Wallet, and Profile.
final List<RouteBase> _routes = <RouteBase>[
  // Splash — shown only while restoring a persisted session on app launch.
  GoRoute(
    path: '/splash',
    parentNavigatorKey: _rootNavigatorKey,
    builder: (BuildContext context, GoRouterState state) {
      return const SplashScreen();
    },
  ),
  // Stateful shell route for the 5 bottom navigation tabs
  // (Home, Chat, Market, Courses, News).
  StatefulShellRoute.indexedStack(
    builder: (BuildContext context, GoRouterState state,
        StatefulNavigationShell navigationShell) {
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

      // Branch 2: Market tab (Paper Trading) — back in the bottom nav, in
      // the centre slot, now that the backend's paper-trading API exists
      // (docs/paper-trading/README.md §3). MarketScreen has no AppBar of its
      // own, so the shell's DynamicTopBar renders above it like on every
      // other tab. Its detail screens stay at the root level (below) so they
      // cover the bottom bar.
      StatefulShellBranch(
        routes: <RouteBase>[
          GoRoute(
            path: '/market',
            builder: (BuildContext context, GoRouterState state) {
              // The gate shows Market only for users with an active Paper
              // Trading wallet; everyone else is sent to subscribe.
              return const PaperTradingGate(child: MarketScreen());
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
          ),
        ],
      ),
    ],
  ),

  // Detail screens reached by pushing from within a tab (Course Detail,
  // Instrument Detail, News Detail) are declared at the root level, NOT
  // nested under their tab's `StatefulShellBranch` — nesting them there
  // would render each screen's own app bar underneath `MainShellScreen`'s
  // `DynamicTopBar` (two stacked top bars) and keep the bottom nav bar
  // showing behind a full-screen detail view, neither of which is wanted.
  // Market (Paper Trading) is the shell's centre tab again — see Branch 2
  // above. Only its detail screen lives here, at the root level.
  // Subscribe + pay for Paper Trading (opened from the Market tab's gate).
  GoRoute(
    path: '/paper-trading/subscribe',
    parentNavigatorKey: _rootNavigatorKey,
    builder: (BuildContext context, GoRouterState state) {
      return const PaperTradingSubscribeScreen();
    },
  ),
  // Full-screen candlestick chart, opened from the detail page's expand button.
  GoRoute(
    path: '/market/chart',
    parentNavigatorKey: _rootNavigatorKey,
    builder: (BuildContext context, GoRouterState state) {
      final args = state.extra as ChartScreenArgs?;
      if (args == null) {
        return const Scaffold(
          body: Center(child: Text('Chart not found')),
        );
      }
      return InstrumentChartScreen(args: args);
    },
  ),
  // Futures: one underlying's expiries and contracts (PHASE_3 §6.1).
  GoRoute(
    path: '/market/futures/:id',
    parentNavigatorKey: _rootNavigatorKey,
    builder: (BuildContext context, GoRouterState state) {
      final id = int.tryParse(state.pathParameters['id'] ?? '');
      if (id == null) {
        return const Scaffold(
          body: Center(child: Text('Futures not found')),
        );
      }
      return FuturesContractsScreen(
        underlyingId: id,
        initialExpiry: state.uri.queryParameters['expiry'],
      );
    },
  ),
  GoRoute(
    path: '/market/detail',
    parentNavigatorKey: _rootNavigatorKey,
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
  GoRoute(
    path: '/courses/:id',
    parentNavigatorKey: _rootNavigatorKey,
    builder: (BuildContext context, GoRouterState state) {
      final courseId = int.parse(state.pathParameters['id']!);
      return CourseDetailScreen(courseId: courseId);
    },
  ),
  GoRoute(
    path: '/news/detail',
    parentNavigatorKey: _rootNavigatorKey,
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
      final args = state.extra as OtpScreenArgs;
      return OtpScreen(args: args);
    },
  ),
  // Terms & Conditions. Opened with `extra: true` from the Login/Signup
  // checkbox to show the sticky "I Agree" button (which pops with `true`);
  // opened without it (e.g. from Profile) it is a plain read-only page.
  GoRoute(
    path: '/terms',
    parentNavigatorKey: _rootNavigatorKey,
    builder: (BuildContext context, GoRouterState state) {
      return LegalDocumentScreen(
        document: termsAndConditions,
        showAgreeButton: state.extra == true,
      );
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
      final args = state.extra as ResetPasswordArgs;
      return ResetPasswordScreen(args: args);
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

  // Exam-taking — a focused, no-bottom-nav flow reached from an unlocked
  // ExamCard on a course's detail screen (§9.2: at most one exam per course).
  GoRoute(
    path: '/exams/:id',
    parentNavigatorKey: _rootNavigatorKey,
    builder: (BuildContext context, GoRouterState state) {
      final examId = int.parse(state.pathParameters['id']!);
      return ExamScreen(examId: examId);
    },
  ),
  // Video/document module-content viewers. Not ID-addressable content in
  // their own right (no deep-link use case), so a transient `extra` args
  // object is the right fit here — same convention as `/otp`.
  GoRoute(
    path: '/course-content/video',
    parentNavigatorKey: _rootNavigatorKey,
    builder: (BuildContext context, GoRouterState state) {
      final args = state.extra as CourseContentArgs;
      return VideoPlayerScreen(args: args);
    },
  ),
  GoRoute(
    path: '/course-content/document',
    parentNavigatorKey: _rootNavigatorKey,
    builder: (BuildContext context, GoRouterState state) {
      final args = state.extra as CourseContentArgs;
      return DocumentViewerScreen(args: args);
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

  // Support — lead-capture tickets, not a chat (REQUIREMENTS.md §10). The
  // ticket list/detail require a session (not in `_publicRoutes` above);
  // the raise-ticket form is reachable both logged-in (from the list's FAB)
  // and logged-out (Login/Signup's "Contact support" link), deciding which
  // flow to run from `authProvider`'s own status rather than a route arg.
  GoRoute(
    path: '/support',
    parentNavigatorKey: _rootNavigatorKey,
    builder: (BuildContext context, GoRouterState state) {
      return const TicketListScreen();
    },
  ),
  GoRoute(
    path: '/support/new',
    parentNavigatorKey: _rootNavigatorKey,
    builder: (BuildContext context, GoRouterState state) {
      return const ContactSupportFormScreen();
    },
  ),
  GoRoute(
    path: '/support/:id',
    parentNavigatorKey: _rootNavigatorKey,
    builder: (BuildContext context, GoRouterState state) {
      final ticketId = int.parse(state.pathParameters['id']!);
      return TicketDetailScreen(ticketId: ticketId);
    },
  ),

  // Top-level placeholder routes pending requirements finalization after client discussion.
  // Do not build out real features for these until product decisions are locked in.
  //
  // NOTE: IPOs no longer has a standalone route here — it's now the Market
  // tab's IPOs sub-tab (REQUIREMENTS.md §2a/§2b), reached via
  // marketTabRequestProvider (see Home's IPOs quick action).
  // Market tab's pinned "Orders" button (REQUIREMENTS.md §2b): the order book,
  // split into Pending · Executed · Cancelled · Rejected · Expired tabs
  // (paper-trading Phase 2). `?status=` picks the first tab.
  GoRoute(
    path: '/orders',
    parentNavigatorKey: _rootNavigatorKey,
    builder: (BuildContext context, GoRouterState state) {
      return OrdersScreen(
        initialStatus: state.uri.queryParameters['status'] ?? 'pending',
      );
    },
  ),
  // Market tab's pinned "Portfolio" button (REQUIREMENTS.md §2b): Positions and
  // Holdings. `?tab=holdings` opens the second tab.
  GoRoute(
    path: '/portfolio',
    parentNavigatorKey: _rootNavigatorKey,
    builder: (BuildContext context, GoRouterState state) {
      return PortfolioScreen(
        initialTab: state.uri.queryParameters['tab'] == 'holdings' ? 1 : 0,
      );
    },
  ),
  // Trade history, opened from the Portfolio's history button.
  GoRoute(
    path: '/portfolio/trades',
    parentNavigatorKey: _rootNavigatorKey,
    builder: (BuildContext context, GoRouterState state) {
      return const TradesScreen();
    },
  ),
  // The Paper Trading wallet breakdown and cash ledger, opened by tapping the
  // balance card at the top of the Market tab.
  GoRoute(
    path: '/paper-trading/wallet',
    parentNavigatorKey: _rootNavigatorKey,
    builder: (BuildContext context, GoRouterState state) {
      return const PaperWalletScreen();
    },
  ),
  // My Notes — search plus notes grouped by course and lesson; reached from
  // the Home tile and the Profile page.
  GoRoute(
    path: '/my-notes',
    parentNavigatorKey: _rootNavigatorKey,
    builder: (BuildContext context, GoRouterState state) {
      return const MyNotesScreen();
    },
  ),
  // Privacy policy (a placeholder document until the client supplies the
  // approved text — see `legal_content.dart`).
  GoRoute(
    path: '/privacy',
    parentNavigatorKey: _rootNavigatorKey,
    builder: (BuildContext context, GoRouterState state) {
      return const LegalDocumentScreen(document: privacyPolicy);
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
];
