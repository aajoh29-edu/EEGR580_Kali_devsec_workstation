#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  scripts/demo-failure.sh [--output-root results/baseline]

Runs intentionally vulnerable baseline security scans from lab/intentional-failures.
Expected behavior: security gate FAIL.
EOF
}

OUTPUT_ROOT="results/baseline"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --output-root) OUTPUT_ROOT="${2:-}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage; exit 2 ;;
  esac
done

STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
OUT_DIR="$OUTPUT_ROOT/$STAMP"
mkdir -p "$OUT_DIR"

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
echo "Baseline output: $OUT_DIR"

set +e
bash "$REPO_ROOT/scripts/verify-security-gates.sh" --mode baseline --output-dir "$OUT_DIR"
RC=$?
set -e

if [[ "$RC" -ne 0 ]]; then
  echo "FAIL: expected vulnerable baseline gate to fail cleanly, but validation did not match."
  exit 1
fi

echo "PASS: baseline demonstration reproduced expected gate failures."
