#!/usr/bin/env bash
# A Docker image TAR must be exported on the HOST first; the toolbox does not mount docker.sock.
set -u
cd /workspace
image=/workspace/results/labapp-image.tar
if [[ ! -s "$image" ]]; then
  echo 'Missing results/labapp-image.tar. From WSL host run:' >&2
  echo '  docker compose build app' >&2
  echo '  docker image save -o results/labapp-image.tar eegr580-vulnerable-flask:lab' >&2
  exit 2
fi
status=/workspace/results/image-exit-codes.csv
printf 'timestamp_utc,tool,exit_code,report_path\n' > "$status"
run() {
  local name="$1" report="$2"; shift 2
  "$@" > "/workspace/results/$name.stdout.log" 2> "/workspace/results/$name.stderr.log"
  local rc=$?
  printf '%s,%s,%d,%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$name" "$rc" "$report" >> "$status"
  echo "$name: exit=$rc; report=$report"
}
run trivy-image results/trivy-image.json \
  trivy image --input "$image" --format json --output /workspace/results/trivy-image.json
run grype-image results/grype-image.json \
  bash -c 'grype docker-archive:/workspace/results/labapp-image.tar -o json > /workspace/results/grype-image.json'
python3 /workspace/scripts/summarize.py || true
