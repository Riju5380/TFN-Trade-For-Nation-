# TFN — Learning Notes

> This file collects "why we did it this way" explanations as the app is
> built, so you're learning concepts, not just copying code. The agent
> should add a short note here whenever it introduces a new concept for
> the first time (a new Riverpod provider type, a new package, a design
> pattern, etc).

## Concepts covered so far

### Riverpod basics (add detail here once Phase 1/2 introduces it)
- What a `Provider` is vs a `StateNotifierProvider`
- Why screens "watch" providers instead of managing their own state

### Feature-first architecture (see ARCHITECTURE.md)
- Why grouping by feature (not by file type) is easier to navigate and learn from
- Why the `repository/` layer isolates backend/API calls from UI code

### Mock data strategy
- Why Phase 1 uses `lib/mock_data/` instead of hardcoding dummy values inside
  widgets — this makes it a one-place swap when real logic comes in

<!--
Add new notes below as concepts are introduced, e.g.:

### OTP verification (Phase 2)
- We mock OTP as "1111" for now since the backend isn't ready.
- Real OTP flow will call `AuthRepository.verifyOtp()`, which will later hit
  a real Laravel endpoint. The UI/provider code won't need to change at all.
-->
