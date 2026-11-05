/// Live Calls screen — reachable from Home's "Live Calls" quick action.
///
/// Displays the real backend-backed feed of structured trading calls (see
/// `docs/LIVE_CALLS_GUIDE.md`), populated once from `GET /live-calls` and
/// then kept live via a Reverb socket subscription. There's no client-side
/// lock/upsell gate anymore — the backend's per-call `audience` field means
/// an ineligible user simply never receives a given call in the first
/// place (see REQUIREMENTS.md §5a).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/feature_flags.dart';
import '../../../core/widgets/app_inline_message.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../providers/live_calls_provider.dart';
import '../widgets/live_call_card.dart';

/// Displays the Live Calls feed.
class LiveCallsScreen extends ConsumerStatefulWidget {
  /// Constructs a [LiveCallsScreen].
  const LiveCallsScreen({super.key});

  @override
  ConsumerState<LiveCallsScreen> createState() => _LiveCallsScreenState();
}

class _LiveCallsScreenState extends ConsumerState<LiveCallsScreen> {
  @override
  void initState() {
    super.initState();
    // Deferred a frame since this mutates liveCallsProvider — calling it
    // synchronously here would run mid-build for whatever widget triggered
    // this screen's navigation (e.g. the Home quick action's badge).
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => ref.read(liveCallsProvider.notifier).markSeen(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(liveCallsProvider);

    return Scaffold(
      appBar: const TfnAppBar(pageTitle: 'Live Calls'),
      body: RefreshIndicator(
        onRefresh: () => ref.read(liveCallsProvider.notifier).refresh(),
        child: _buildBody(ref, state),
      ),
    );
  }

  /// Picks the loading/error/empty/list state to show, per [state].
  Widget _buildBody(WidgetRef ref, LiveCallsState state) {
    if (state.isLoading && state.calls.isEmpty) {
      return _scrollable(const Center(child: CircularProgressIndicator()));
    }

    if (state.error != null && state.calls.isEmpty) {
      return _scrollable(
        AppInlineMessage(
          message: state.error!,
          icon: Icons.error_outline_rounded,
          onRetry: () => ref.read(liveCallsProvider.notifier).refresh(),
        ),
      );
    }

    if (state.calls.isEmpty) {
      return _scrollable(
        const AppInlineMessage(
          message: kPaperTradingEnabled
              ? 'No live calls right now. Purchase a course or subscribe '
                  'to Paper Trading to unlock exclusive calls, or check back '
                  'soon.'
              : 'No live calls right now. Purchase a course to unlock '
                  'exclusive calls, or check back soon.',
          icon: Icons.campaign_outlined,
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16.0),
      itemCount: state.calls.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) => LiveCallCard(call: state.calls[index]),
    );
  }

  /// Wraps a centered [child] in a scrollable so pull-to-refresh keeps
  /// working even on the loading/error/empty states, none of which are a
  /// scrollable list by themselves.
  Widget _scrollable(Widget child) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: child,
        ),
      ),
    );
  }
}
