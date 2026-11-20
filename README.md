# TFN — Trade For Nation

A Flutter app for learning stock trading risk-free: paper trading with virtual
money, paid courses with exams and certificates, admin-approved news, live
trading calls and a community chat. The Laravel backend is built separately.

## Run it
```
flutter pub get
flutter run          # debug build, installs as "TFN Rebuild" next to a normal build
flutter test
flutter analyze
```
Needs Flutter 3.50.1. Release builds must pass the production API and Reverb
settings with `--dart-define` (see PROGRESS.md, History → Live Calls).

## Docs
| File | What it's for |
|------|---------------|
| [CLAUDE.md](CLAUDE.md) | Start here: project overview, phases, coding conventions (Claude Code loads it automatically) |
| [REQUIREMENTS.md](REQUIREMENTS.md) | Every feature and its scope |
| [ARCHITECTURE.md](ARCHITECTURE.md) | Folder structure and why |
| [PROGRESS.md](PROGRESS.md) | Current status, recent work, condensed history |
| [REBUILD_PLAN.md](REBUILD_PLAN.md) | The current redesign: client's change list, steps, decisions |
| [design_reference/](design_reference/README.md) | Screenshots and notes of the new design |
| [docs/backend/](docs/backend/) | Backend API docs (`BACKEND_API_STATUS.md` is current and wins) |
| [docs/handoff/](docs/handoff/) | Specs for other developers (paper trading, admin panel) |
