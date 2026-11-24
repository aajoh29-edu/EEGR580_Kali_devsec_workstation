#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  scripts/verify-security-gates.sh --mode baseline|remediated --output-dir <dir>

Description:
  Validates Semgrep + Trivy + Grype high/critical security gate behavior.
  - baseline: expects gate failure from intentional vulnerable fixture
  - remediated: expects gate pass for app_remediated
EOF
}

MODE=""
OUTPUT_DIR=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --mode) MODE="${2:-}"; shift 2 ;;
    --output-dir) OUTPUT_DIR="${2:-}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $1" >&2; usage; exit 2 ;;
  esac
done

if [[ -z "$MODE" || -z "$OUTPUT_DIR" ]]; then
  usage
  exit 2
fi

if ! command -v docker >/dev/null 2>&1; then
  echo "docker is required" >&2
  exit 2
fi
if ! docker info >/dev/null 2>&1; then
  echo "docker daemon is not reachable; start Docker Desktop/Engine first." >&2
  exit 2
fi

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
mkdir -p "$OUTPUT_DIR"

if [[ "$MODE" == "baseline" ]]; then
  TARGET_DIR="$REPO_ROOT/lab/intentional-failures/app"
  TARGET_IN_CONTAINER="/repo/lab/intentional-failures/app"
  DOCKERFILE="$TARGET_DIR/Dockerfile"
  IMAGE_TAG="eegr580-security-gate:baseline"
  EXPECTED="fail"
elif [[ "$MODE" == "remediated" ]]; then
  TARGET_DIR="$REPO_ROOT/app_remediated"
  TARGET_IN_CONTAINER="/repo/app_remediated"
  DOCKERFILE="$TARGET_DIR/Dockerfile"
  IMAGE_TAG="eegr580-security-gate:remediated"
  EXPECTED="pass"
else
  echo "Unsupported --mode: $MODE" >&2
  exit 2
fi

SEMGREP_JSON="$OUTPUT_DIR/semgrep.json"
TRIVY_JSON="$OUTPUT_DIR/trivy-image.json"
GRYPE_JSON="$OUTPUT_DIR/grype-image.json"
SUMMARY_JSON="$OUTPUT_DIR/gate-summary.json"
SUMMARY_CSV="$OUTPUT_DIR/gate-summary.csv"

echo "Building image: $IMAGE_TAG"
docker build --file "$DOCKERFILE" --tag "$IMAGE_TAG" "$TARGET_DIR" >"$OUTPUT_DIR/docker-build.stdout.log" 2>"$OUTPUT_DIR/docker-build.stderr.log"

echo "Running Semgrep"
set +e
docker run --rm -v "$REPO_ROOT:/repo" -v "$OUTPUT_DIR:/out" -w /repo semgrep/semgrep:1.99.0 \
  semgrep scan --metrics=off --config /repo/rules/semgrep.yml --json \
  --output "/out/semgrep.json" "$TARGET_IN_CONTAINER" \
  >"$OUTPUT_DIR/semgrep.stdout.log" 2>"$OUTPUT_DIR/semgrep.stderr.log"
SEMGREP_RC=$?

echo "Running Trivy"
docker run --rm -v /var/run/docker.sock:/var/run/docker.sock -v "$OUTPUT_DIR:/out" aquasec/trivy:0.57.1 \
  image --format json --output /out/trivy-image.json "$IMAGE_TAG" \
  >"$OUTPUT_DIR/trivy.stdout.log" 2>"$OUTPUT_DIR/trivy.stderr.log"
TRIVY_RC=$?

echo "Running Grype"
docker run --rm -v /var/run/docker.sock:/var/run/docker.sock -v "$OUTPUT_DIR:/out" anchore/grype:v0.84.0 \
  "$IMAGE_TAG" -o json >/out/grype-image.json 2>"$OUTPUT_DIR/grype.stderr.log"
GRYPE_RC=$?
set -e

if [[ "$SEMGREP_RC" -ne 0 || "$TRIVY_RC" -ne 0 || "$GRYPE_RC" -ne 0 ]]; then
  echo "Scanner execution failed: semgrep=$SEMGREP_RC trivy=$TRIVY_RC grype=$GRYPE_RC" >&2
  exit 2
fi

python3 "$REPO_ROOT/scripts/parse-security-reports.py" \
  --semgrep-json "$SEMGREP_JSON" \
  --trivy-json "$TRIVY_JSON" \
  --grype-json "$GRYPE_JSON" \
  --summary-json "$SUMMARY_JSON" \
  --summary-csv "$SUMMARY_CSV"
PARSE_RC=$?

if [[ "$EXPECTED" == "fail" && "$PARSE_RC" -eq 1 ]]; then
  echo "Expected failure confirmed for baseline."
  exit 0
fi
if [[ "$EXPECTED" == "pass" && "$PARSE_RC" -eq 0 ]]; then
  echo "Expected pass confirmed for remediated target."
  exit 0
fi

echo "Unexpected gate behavior. mode=$MODE parse_rc=$PARSE_RC expected=$EXPECTED" >&2
exit 1
