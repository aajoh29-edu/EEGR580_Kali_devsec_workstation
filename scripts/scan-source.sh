#!/usr/bin/env bash
# All scanner executables run INSIDE the Kali toolbox. Never suppress error logs.
set -u
mkdir -p /workspace/results
cd /workspace
results=/workspace/results
status_file="$results/scan-exit-codes.csv"
printf 'timestamp_utc,tool,exit_code,report_path\n' > "$status_file"

run() {
  local name="$1" report="$2"; shift 2
  local timestamp rc
  timestamp="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "===== $name ====="
  "$@" > "$results/${name}.stdout.log" 2> "$results/${name}.stderr.log"
  rc=$?
  printf '%s,%s,%s,%s\n' "$timestamp" "$name" "$rc" "$report" >> "$status_file"
  if [[ "$rc" -eq 0 ]]; then
    echo "Completed: $name (exit 0)"
  else
    echo "Attention: $name exited $rc — may mean findings OR a scanner/runtime error."
    echo "Inspect results/${name}.stderr.log and the JSON report."
  fi
}

run gitleaks results/gitleaks.json \
  gitleaks dir --no-banner --redact=100 \
  --config /workspace/config/gitleaks.toml \
  --report-format json --report-path /workspace/results/gitleaks.json \
  /workspace/app

run semgrep results/semgrep.json \
  semgrep scan --metrics=off --config /workspace/rules/semgrep.yml \
  --json --output /workspace/results/semgrep.json /workspace/app

run checkov results/checkov.json \
  bash -c 'checkov --file /workspace/app/Dockerfile --framework dockerfile --output json > /workspace/results/checkov.json'

run trivy-filesystem results/trivy-fs.json \
  trivy fs --scanners vuln,secret,misconfig \
  --format json --output /workspace/results/trivy-fs.json /workspace/app

run grype-filesystem results/grype-fs.json \
  bash -c 'grype dir:/workspace/app -o json > /workspace/results/grype-fs.json'

python3 /workspace/scripts/summarize.py || true
printf '\nSaved reports in /workspace/results (host ./results).\n'
