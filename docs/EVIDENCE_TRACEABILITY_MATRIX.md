# Evidence-to-Report Traceability Matrix

| Report claim | Evidence artifact(s) | Notes |
|---|---|---|
| Baseline intentionally vulnerable app uses outdated Flask/Werkzeug/requests/urllib3 versions. | `evidence/baseline/app/requirements.txt`, `evidence/baseline/manifest-sha256.csv` | Hashes preserve immutable baseline. |
| Baseline source scanning reported a single Semgrep policy finding and one Gitleaks finding. | `results/semgrep.json`, `results/gitleaks.json`, `results/scan-exit-codes.csv` | Semgrep rule updated later; baseline run was recorded before that update. |
| Baseline dependency scan reported 23 filesystem CVEs. | `results/trivy-fs.json`, `results/grype-fs.json`, `results/findings-summary.txt` | Trivy and Grype both reported 23 FS vulnerabilities. |
| Baseline image scan reported substantially higher vulnerability counts than filesystem-only scan. | `results/trivy-image.json`, `results/grype-image.json`, `results/image-exit-codes.csv`, `results/findings-summary.txt` | Includes OS package vulnerabilities in image context. |
| Baseline Checkov findings show missing container hardening controls. | `results/checkov.json`, `results/report-assets/checkov_failed_checks.csv` | CKV_DOCKER_2 and CKV_DOCKER_3 failed. |
| Service exposure and runtime version were validated with Nmap and HTTP capture. | `results/nmap-app.txt`, `results/http-packets.tsv`, `results/flask-traffic.pcapng` | Shows TCP/5000 and Werkzeug 2.2.3 banner at test time. |
| Toolchain versions were recorded for reproducibility. | `results/versions.txt` | Includes Semgrep, Trivy, Grype, ZAP, and system details. |
| Baseline artifacts were preserved with SHA-256 manifest. | `evidence/baseline/manifest-sha256.csv` | Supports integrity and auditability. |
| Security gate/automation implementation exists but remains partially unvalidated in current environment. | `scripts/verify-security-gates.sh`, `scripts/run-security-demo.sh`, `.github/workflows/security-gates.yml`, `docs/AGENT_PROGRESS.md` | Docker daemon unavailable during this session prevented full runtime rerun. |
| Report charts were derived from measured artifacts only. | `scripts/build-report-assets.py`, `results/report-assets/*` | No synthetic remediated findings were introduced. |
