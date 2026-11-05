/// Riverpod provider for the current user's own certificates.
///
/// Replaces the Phase 1 `coursesProvider`-derived pending/approved demo with
/// a real fetch of `GET /certificates` (§5.11), which returns both approved
/// and (since 13 Aug 2026) rejected rows — never a still-pending one.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/course_model.dart';
import '../repository/course_repository.dart';

/// The Certifications screen's current state.
class CertificatesState {
  /// The user's own certificates (approved and rejected), newest-fetched-
  /// order (the backend doesn't guarantee any particular sort).
  final List<Certificate> certificates;

  /// True while a fetch is in flight.
  final bool isLoading;

  /// The most recent fetch failure's message, or `null`.
  final String? error;

  /// Constructs a [CertificatesState].
  const CertificatesState({
    this.certificates = const [],
    this.isLoading = false,
    this.error,
  });

  /// Copies this state, replacing only the fields passed in.
  CertificatesState copyWith({
    List<Certificate>? certificates,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return CertificatesState(
      certificates: certificates ?? this.certificates,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// [StateNotifier] managing [CertificatesState].
class CertificatesNotifier extends StateNotifier<CertificatesState> {
  final CourseRepository _repository;
  final Ref _ref;

  /// Constructs a [CertificatesNotifier] and immediately fetches.
  CertificatesNotifier(this._repository, this._ref)
      : super(const CertificatesState()) {
    fetch();
  }

  /// Fetches (or re-fetches) the user's own certificates.
  ///
  /// Guards every `state =` after an `await` with [mounted]: this provider
  /// is `.autoDispose`, and `ExamAttemptNotifier.submit()` invalidates it
  /// on a pass even when no screen is currently watching it (e.g. the user
  /// hasn't opened the Certifications tab this session) — Riverpod
  /// recreates and immediately disposes an unwatched autoDispose provider
  /// on invalidation, so this fetch's `await` can resolve after that
  /// dispose already happened.
  Future<void> fetch() async {
    final token = _ref.read(authProvider).token;
    if (token == null) return;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final certificates = await _repository.fetchCertificates(token: token);
      if (!mounted) return;
      state = state.copyWith(certificates: certificates, isLoading: false);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        await _ref.read(authProvider.notifier).logout();
        return;
      }
      state = state.copyWith(isLoading: false, error: e.message);
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        error: 'Something went wrong loading certificates.',
      );
    }
  }

  /// Re-fetches (pull-to-refresh).
  Future<void> refresh() => fetch();

  /// Background refresh used by auto-refresh: no spinner, no error, and the
  /// current list stays if the request fails.
  Future<void> refreshSilently() async {
    final token = _ref.read(authProvider).token;
    if (token == null || state.isLoading) return;
    try {
      final certificates = await _repository.fetchCertificates(token: token);
      if (!mounted) return;
      state = state.copyWith(certificates: certificates);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        await _ref.read(authProvider.notifier).logout();
      }
    } catch (_) {
      // Ignored: keep showing the last good data.
    }
  }
}

/// Provider exposing [CertificatesState] and [CertificatesNotifier].
///
/// `.autoDispose` so leaving the Certificates tab and coming back always
/// re-fetches — there's no push notification for certificate approval
/// (`docs/COURSES_GUIDE.md` §B6 explicitly recommends polling on natural
/// refresh points instead).
final certificatesProvider =
    StateNotifierProvider.autoDispose<CertificatesNotifier, CertificatesState>(
        (ref) {
  return CertificatesNotifier(ref.watch(courseRepositoryProvider), ref);
});
