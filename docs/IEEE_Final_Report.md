# Container and DevSecOps Security: Automated Security Testing, Vulnerability Remediation, and CI/CD Enforcement in an Isolated Educational Lab

**Author:** Aaron Johnson  
**Course:** EEGR 580  
**Date:** 2026-11-23

## Abstract

This project implemented and evaluated a containerized DevSecOps security workflow for an intentionally vulnerable Flask-based educational application. The work preserved an immutable baseline, executed static and vulnerability scans, and added automation for reproducible gate validation, before/after comparison, and CI/CD security enforcement. Measured baseline results showed 23 dependency vulnerabilities in filesystem scans and substantially higher counts in container image scans (378 by Trivy, 381 by Grype), one Semgrep policy finding, one Gitleaks finding, and two Checkov Dockerfile hardening failures. The engineering extension added remediated application artifacts, non-root and health-check hardening controls, gate scripts, OWASP ZAP baseline automation, SBOM generation in GitHub Actions, and DefectDojo import scaffolding. However, full runtime revalidation of remediated outcomes in this session was blocked by Docker daemon unavailability; therefore, no remediated vulnerability reductions are claimed here without execution evidence. The report demonstrates how to preserve vulnerable evidence for pedagogy while implementing production-oriented gate logic for High/Critical findings, and it provides an evidence traceability matrix to map all conclusions to artifacts.

## 1. Introduction and Problem Statement

Modern software delivery frequently uses containers and CI/CD pipelines, but many educational and prototype environments fail to enforce security controls consistently. This project addresses that gap by combining vulnerability scanning, secure container engineering, and gate enforcement in a reproducible lab pipeline.

The core problem is dual-purpose: (1) preserve intentionally vulnerable software for security education and demonstration, and (2) implement realistic controls that would block vulnerable production artifacts. The tension is operational and ethical: destructive cleanup of vulnerable baseline artifacts breaks reproducibility, while ungoverned inclusion of those artifacts in deployment paths increases risk.

The project objective was to produce a measurable, auditable workflow that can demonstrate both failure (vulnerable baseline) and remediation (hardened target), while retaining integrity and traceability of original evidence.

## 2. Background and Literature Review

NIST SP 800-218 defines the Secure Software Development Framework (SSDF) and emphasizes integrating security throughout development and delivery workflows [1]. NIST SP 800-190 provides container-specific control guidance including image composition, runtime protection, and orchestration risks [2]. OWASP Top 10 and API Security guidance reinforce common failure modes around vulnerable components, security misconfiguration, and insufficient monitoring [3], [4].

In tool-specific practice, Semgrep supports policy-as-code static analysis [5], Trivy and Grype provide broad vulnerability visibility across application and image layers [6], [7], and Checkov extends policy checks to infrastructure and Dockerfile controls [8]. CycloneDX supports SBOM generation for component visibility and supply-chain analysis [9]. OWASP ZAP baseline scanning provides passive web security checks suitable for authorized pre-production testing [10]. DefectDojo supports vulnerability lifecycle tracking and reimport workflows needed for recurring scans [11].

This project applies these references to a constrained container lab that intentionally includes vulnerable controls and dependencies to support repeatable demonstrations.

## 3. Methodology and Lab Environment

### 3.1 Environment

- Host: Windows 11 with WSL2 and Docker Desktop
- Security toolbox: Kali Linux container with Semgrep, Trivy, Grype, Gitleaks, Checkov, Nmap, Wireshark/TShark, and OWASP ZAP
- Target app: Flask service on internal Docker network, port 5000
- Evidence storage: `results/` and immutable baseline copy in `evidence/baseline/`

### 3.2 Architecture

```mermaid
flowchart LR
    Dev[Developer / VS Code + Git] --> Repo[(Git Repository)]
    Repo --> CI[GitHub Actions security-gates workflow]
    Repo --> Scripts[Local scripts/*]
    Scripts --> Toolbox[Kali toolbox container]
    Scripts --> Target[Vulnerable or remediated app container]
    Toolbox --> Scanners[Semgrep / Trivy / Grype / Gitleaks / Checkov / ZAP]
    Scanners --> Results[(results/ evidence)]
    Results --> Compare[compare-scans.py]
    Compare --> Report[IEEE report + traceability]
    Results --> Dojo[DefectDojo import (optional)]
```

### 3.3 Baseline Preservation Strategy

The project used two safeguards:

1. Immutable baseline evidence directory (`evidence/baseline/`) including SHA-256 manifest.
2. Isolated intentional failure fixture (`lab/intentional-failures/`) to separate demonstrative vulnerabilities from remediated application artifacts.

This approach preserves reproducibility while minimizing accidental deployment of known-vulnerable material.

## 4. Tools Used and Tool Comparison

| Tool | Purpose in project | Measured baseline result summary |
|---|---|---|
| Gitleaks | Secret detection | 1 finding (`results/gitleaks.json`) |
| Semgrep | SAST/policy checks | 1 finding (`results/semgrep.json`) |
| Checkov | Dockerfile IaC/container checks | 2 failed checks (`CKV_DOCKER_2`, `CKV_DOCKER_3`) |
| Trivy | Filesystem + image vulnerabilities | 23 FS CVEs; 378 image CVEs |
| Grype | Filesystem + image vulnerabilities | 23 FS CVEs; 381 image CVEs |
| OWASP ZAP | Baseline DAST (passive) | Script added; rerun blocked in this session |
| GitHub Actions | CI/CD gate automation | Workflow created: `.github/workflows/security-gates.yml` |
| DefectDojo | Vulnerability lifecycle tracking | Import script implemented; live run pending credentials/service |

Measured scanner outputs indicate expected differences between scanner scope and data sources (application filesystem versus full image layers).

## 5. Results and Analysis

### 5.1 Baseline Findings

Measured baseline summary (from `results/findings-summary.txt`):

- Trivy filesystem: **23** vulnerabilities
- Grype filesystem: **23** vulnerabilities
- Trivy image: **378** vulnerabilities
- Grype image: **381** vulnerabilities
- Semgrep: **1** finding
- Gitleaks: **1** finding
- Checkov: **2** failed checks

Baseline Trivy filesystem severity distribution (derived from `results/trivy-fs.json`):

- High: 8
- Medium: 14
- Low: 1
- Critical: 0

Tracked dependency findings for project-critical libraries showed multiple CVEs/GHSAs affecting Flask 2.2.5, Werkzeug 2.2.3, requests 2.28.1, and urllib3 1.26.5.

### 5.2 Security Gate and Hardening Engineering Progress

Implemented engineering changes include:

- `app_remediated/` with upgraded dependencies and hardened Dockerfile:
  - non-root runtime user
  - functional health check
  - pinned base image digest
  - multi-stage virtual environment copy strategy
- Gate and demonstration scripts:
  - `verify-security-gates.sh`
  - `demo-failure.sh`
  - `demo-remediation.sh`
  - `run-security-demo.sh`
  - `compare-scans.py`
  - `run-zap-baseline.sh`
- CI workflow:
  - `.github/workflows/security-gates.yml`
  - required baseline fail/remediated pass checks
  - SBOM generation (CycloneDX via Trivy)
  - artifact upload on failure (`if: always()`)

### 5.3 Runtime Validation State and Blockers

This session could not execute full runtime validation because Docker daemon access was unavailable in the current environment. Therefore:

- no remediated rescan evidence was produced in this session;
- no ZAP baseline rerun was produced in this session;
- no new SBOM was generated in this session;
- no live DefectDojo API import was executed in this session.

These are explicitly tracked as pending tasks, not assumed successful outcomes.

### 5.4 Figures and Tables

**Figure 1:** Baseline findings by scanner  
`results/report-assets/baseline-findings-by-scanner.png`

**Figure 2:** Baseline Trivy severity distribution  
`results/report-assets/baseline-trivy-severity.png`

**Figure 3:** Validation execution status (measured vs pending)  
`results/report-assets/validation-status-before-after.png`

**Table 1:** Baseline tool totals  
`results/report-assets/baseline_tool_totals.csv`

**Table 2:** Tracked dependency CVE counts  
`results/report-assets/tracked_dependency_cve_counts.csv`

## 6. Recommendations and Mitigation Strategies

1. Execute `scripts/run-security-demo.sh` in an environment with Docker daemon access and archive full outputs under a timestamped directory.
2. Run `scripts/run-zap-baseline.sh` against authorized local target and capture JSON/HTML/Markdown outputs.
3. Require the `security-gates` workflow check via repository branch ruleset and require signed commits for protected branches.
4. Integrate periodic dependency updates with controlled compatibility checks and explicit lockfile governance.
5. Use DefectDojo reimport workflow to avoid duplicate findings and maintain historical remediation state.
6. Keep `lab/intentional-failures` outside deployable build contexts and production release pipelines.

## 7. Ethical and Legal Considerations

The project deliberately preserves vulnerabilities for educational purposes; therefore, strict isolation and non-deployment controls are mandatory. Vulnerability testing was constrained to authorized local lab targets. Active scanning of non-authorized systems is explicitly out of scope. Evidence handling avoids secret leakage by retaining redacted reports and controlled local storage paths.

## 8. Conclusion and Future Work

The project established a reproducible baseline and implemented a substantial portion of production-grade security engineering controls, including gate automation, hardened deployment artifacts, and structured evidence management. Measured baseline results provide a defensible starting point for remediation evaluation. The remaining work is primarily execution validation under an available Docker runtime plus CI/DefectDojo service access. Future work should complete remediated scans, quantify CVE reduction with actual post-remediation data, validate ZAP outcomes, and finalize branch-policy enforcement evidence.

## 9. References

[1] NIST, *Secure Software Development Framework (SSDF) Version 1.1: Recommendations for Mitigating the Risk of Software Vulnerabilities*, NIST SP 800-218, Feb. 2022. [Online]. Available: https://csrc.nist.gov/pubs/sp/800/218/final  
[2] NIST, *Application Container Security Guide*, NIST SP 800-190, Sep. 2017. [Online]. Available: https://csrc.nist.gov/pubs/sp/800/190/final  
[3] OWASP Foundation, *OWASP Top 10:2021*. [Online]. Available: https://owasp.org/www-project-top-ten/  
[4] OWASP Foundation, *OWASP API Security Top 10*. [Online]. Available: https://owasp.org/www-project-api-security/  
[5] Semgrep, *Semgrep Documentation*. [Online]. Available: https://semgrep.dev/docs/  
[6] Aqua Security, *Trivy Documentation*. [Online]. Available: https://trivy.dev/latest/docs/  
[7] Anchore, *Grype Documentation*. [Online]. Available: https://github.com/anchore/grype  
[8] Bridgecrew, *Checkov Documentation*. [Online]. Available: https://www.checkov.io/  
[9] CycloneDX, *CycloneDX Specification Overview*. [Online]. Available: https://cyclonedx.org/specification/overview/  
[10] OWASP Foundation, *OWASP ZAP Documentation*. [Online]. Available: https://www.zaproxy.org/docs/  
[11] DefectDojo, *DefectDojo Documentation*. [Online]. Available: https://docs.defectdojo.com/

## 10. Appendix A: Reproducible Commands

```bash
docker info
bash scripts/run-security-demo.sh
bash scripts/run-zap-baseline.sh
python3 scripts/import-defectdojo.py --engagement-id <id> --reports-dir results/ci
```

---

### Report Integrity Notes

- All quantitative findings in this report were taken from existing repository evidence.
- No remediated scan counts were fabricated.
- See `docs/EVIDENCE_TRACEABILITY_MATRIX.md` for artifact-level claim mapping.
