#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  scripts/run-zap-baseline.sh [--target-url http://127.0.0.1:5000] [--output-root results/zap]

Runs OWASP ZAP baseline scan against the local authorized lab target.
EOF
}

TARGET_URL="http://127.0.0.1:5000"
OUTPUT_ROOT="results/zap"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --target-url) TARGET_URL="${2:-}"; shift 2 ;;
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

STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
OUT_DIR="$OUTPUT_ROOT/$STAMP"
mkdir -p "$OUT_DIR"

APP_CID=""
cleanup() {
  if [[ -n "$APP_CID" ]]; then
    docker rm -f "$APP_CID" >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT

if ! curl -fsS "$TARGET_URL/health" >"$OUT_DIR/pre-zap-health.json" 2>"$OUT_DIR/pre-zap-health.stderr.log"; then
  docker build -f app_remediated/Dockerfile -t eegr580-zap-target:latest app_remediated >"$OUT_DIR/docker-build.stdout.log" 2>"$OUT_DIR/docker-build.stderr.log"
  APP_CID="$(docker run -d -p 5000:5000 eegr580-zap-target:latest)"
  for _ in {1..30}; do
    if curl -fsS "$TARGET_URL/health" >"$OUT_DIR/pre-zap-health.json" 2>"$OUT_DIR/pre-zap-health.stderr.log"; then
      break
    fi
    sleep 1
  done
fi

docker run --rm -v "$(pwd)/$OUT_DIR:/zap/wrk:rw" ghcr.io/zaproxy/zaproxy:stable \
  zap-baseline.py -t "$TARGET_URL" -J zap-report.json -r zap-report.html -w zap-report.md \
  >"$OUT_DIR/zap.stdout.log" 2>"$OUT_DIR/zap.stderr.log"

echo "ZAP output directory: $OUT_DIR"
