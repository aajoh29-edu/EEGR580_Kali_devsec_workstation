#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  scripts/run-security-demo.sh [--output-root results]

Runs end-to-end baseline failure + remediated pass demonstration and comparison.
EOF
}

OUTPUT_ROOT="results"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --output-root) OUTPUT_ROOT="${2:-}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage; exit 2 ;;
  esac
done

if ! command -v docker >/dev/null 2>&1; then
  echo "docker is required" >&2
  exit 2
fi
if ! docker info >/dev/null 2>&1; then
  echo "docker daemon is not reachable; start Docker Desktop/Engine first." >&2
  exit 2
fi

if ! command -v python3 >/dev/null 2>&1; then
  echo "python3 is required" >&2
  exit 2
fi

STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
DEMO_ROOT="$OUTPUT_ROOT/security-demo/$STAMP"
BASELINE_DIR="$DEMO_ROOT/baseline"
REMEDIATED_DIR="$DEMO_ROOT/remediated"
COMPARISON_DIR="$DEMO_ROOT/comparison"
mkdir -p "$BASELINE_DIR" "$REMEDIATED_DIR" "$COMPARISON_DIR"

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
echo "Demo root: $DEMO_ROOT"

bash "$REPO_ROOT/scripts/demo-failure.sh" --output-root "$DEMO_ROOT/baseline-runs"
bash "$REPO_ROOT/scripts/demo-remediation.sh" --output-root "$DEMO_ROOT/remediated-runs"

LATEST_BASELINE="$(ls -1d "$DEMO_ROOT"/baseline-runs/* 2>/dev/null | tail -n 1)"
LATEST_REMEDIATED="$(ls -1d "$DEMO_ROOT"/remediated-runs/* 2>/dev/null | tail -n 1)"

if [[ -z "$LATEST_BASELINE" || -z "$LATEST_REMEDIATED" ]]; then
  echo "Missing baseline/remediated outputs." >&2
  exit 1
fi

cp -R "$LATEST_BASELINE"/. "$BASELINE_DIR"/
cp -R "$LATEST_REMEDIATED"/. "$REMEDIATED_DIR"/

python3 "$REPO_ROOT/scripts/compare-scans.py" \
  --baseline-dir "$BASELINE_DIR" \
  --remediated-dir "$REMEDIATED_DIR" \
  --out-dir "$COMPARISON_DIR"

cat >"$DEMO_ROOT/summary.txt" <<EOF
Security demo completed.
Baseline evidence: $BASELINE_DIR
Remediated evidence: $REMEDIATED_DIR
Comparison evidence: $COMPARISON_DIR
EOF

echo "Final evidence directory: $DEMO_ROOT"
