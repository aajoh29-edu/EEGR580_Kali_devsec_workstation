#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  scripts/demo-remediation.sh [--output-root results/remediated]

Builds and validates remediated application security gates.
Expected behavior: security gate PASS.
EOF
}

OUTPUT_ROOT="results/remediated"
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
echo "Remediation output: $OUT_DIR"

bash "$REPO_ROOT/scripts/verify-security-gates.sh" --mode remediated --output-dir "$OUT_DIR"

IMAGE="eegr580-security-gate:remediated"
CID="$(docker run -d -p 5000:5000 "$IMAGE")"
cleanup() {
  docker rm -f "$CID" >/dev/null 2>&1 || true
}
trap cleanup EXIT

for _ in {1..30}; do
  if curl -fsS http://127.0.0.1:5000/health >"$OUT_DIR/health.json" 2>"$OUT_DIR/curl-health.stderr.log"; then
    break
  fi
  sleep 1
done

if [[ ! -s "$OUT_DIR/health.json" ]]; then
  echo "Remediated app health endpoint did not become ready." >&2
  exit 1
fi

echo "PASS: remediated gate checks succeeded and health endpoint responded."
