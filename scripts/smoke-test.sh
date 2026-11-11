#!/usr/bin/env bash
set -u
mkdir -p /workspace/results
outfile=/workspace/results/versions.txt
{
  echo "EEGR 580 Kali container smoke test"
  echo "UTC: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "OS: $(cat /etc/os-release | grep '^PRETTY_NAME=' | head -1)"
  echo "Kernel: $(uname -r)"
  echo "----"
} > "$outfile"

fail=0
check() {
  local tool="$1"; shift
  echo "===== $tool =====" | tee -a "$outfile"
  if "$@" >>"$outfile" 2>&1; then
    echo "PASS: $tool"
  else
    echo "FAIL: $tool" | tee -a "$outfile"
    fail=1
  fi
}
check Kali cat /etc/os-release
check Nmap nmap --version
check Wireshark-TShark tshark --version
check Wireshark-GUI wireshark --version
check XFCE bash -c "command -v startxfce4"
check TigerVNC bash -c "command -v tigervncserver"
check noVNC bash -c "test -f /usr/share/novnc/vnc.html"
check xrdp bash -c "command -v xrdp && command -v xrdp-sesman"
check Firefox firefox-esr --version
check Gitleaks gitleaks version
check Semgrep semgrep --version
check Checkov checkov --version
check Trivy trivy --version
check Grype grype version
check OWASP-ZAP zaproxy -version
check Python python3 --version
check Curl curl --version
check Git git --version
check Network-Target curl -fsS --retry 8 --retry-connrefused --retry-delay 1 http://app:5000/health

echo "Smoke-test evidence: $outfile"
exit "$fail"
