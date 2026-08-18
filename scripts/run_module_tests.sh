#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ENDPOINT="${ANALYTICS_ENDPOINT:-http://127.0.0.1:8091}"
BIN="${BLAZIUM_BIN:-}"

if [[ -z "$BIN" ]]; then
  for c in \
    "$ROOT/../base_blazium/bin/blazium.linuxbsd.editor.tests.x86_64" \
    "$ROOT/../base_blazium/bin/blazium.linuxbsd.editor.x86_64" \
    "blazium"; do
    if command -v "$c" >/dev/null 2>&1 || [[ -x "$c" ]]; then
      BIN="$c"
      break
    fi
  done
fi
if [[ -z "$BIN" ]]; then
  echo "Blazium binary not found. Set BLAZIUM_BIN." >&2
  exit 1
fi

deadline=$((SECONDS + 120))
until curl -fsS "$ENDPOINT/health" >/dev/null; do
  if (( SECONDS >= deadline )); then
    echo "Timed out waiting for $ENDPOINT/health" >&2
    exit 1
  fi
  sleep 2
done

export ANALYTICS_LIVE=1
export ANALYTICS_ENDPOINT="$ENDPOINT"
"$BIN" --headless --path "$ROOT" -s run_tests.gd

body="$(curl -fsS "$ENDPOINT/v1/events?app_id=analytics-module-test&build_id=dev-local")"
echo "$body" | grep -q analytics-module-test
echo "Server list contains analytics-module-test."
