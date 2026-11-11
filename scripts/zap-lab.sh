#!/usr/bin/env bash
# Headless OWASP ZAP quick scan, constrained to the Compose lab app only.
set -u
mkdir -p /workspace/results /workspace/results/zap-work
export HOME=/workspace/results/zap-work
export JAVA_TOOL_OPTIONS=-Djava.awt.headless=true
# ZAP quick scan can take minutes; Java/ZAP logs retained if it fails.
zaproxy -cmd -notel -quickurl 'http://app:5000/' \
  -quickout /workspace/results/zap-report.html \
  > /workspace/results/zap.stdout.log 2> /workspace/results/zap.stderr.log
rc=$?
echo "ZAP exit=$rc; HTML report=results/zap-report.html"
exit "$rc"
