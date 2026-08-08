#!/bin/bash
# Blocks the turn from ending if .dart files changed but PROGRESS.md wasn't updated
if git diff --name-only HEAD | grep -q '\.dart$'; then
  if ! git diff --name-only HEAD | grep -q 'PROGRESS.md'; then
    echo "Dart files were changed this turn but PROGRESS.md wasn't updated. Add a dated log entry before finishing." >&2
    exit 2
  fi
fi
exit 0