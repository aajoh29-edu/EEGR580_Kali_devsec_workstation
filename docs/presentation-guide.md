# EEGR 580 Deliverable 2: Weekly 5-slide presentation format

**Five minutes speaking + two minutes Q&A**

| Slide | Max speaking time | Evidence to show |
|---|---:|---|
| 1. Title / topic / week | 20 seconds | Name: Aaron Johnson; Topic 22 |
| 2. Progress since last week | 65 seconds | Completed checklist, build/run milestones |
| 3. Tools in action | 110 seconds | Terminal screenshots, Nmap output, PCAP, scanner findings |
| 4. Challenges & solutions | 60 seconds | Actual error and resolution, or remaining blocker |
| 5. Next steps | 45 seconds | Concrete two or three experiments next week |

## Update 2 — Background / tool selection

- Explain NIST SSDF (SP 800-218), OWASP Top 10:2025, and the reason to shift security checks left.
- Clearly label **class tools:** Kali Linux, Nmap, Wireshark (TShark capture).
- **Research tools:** Gitleaks, Semgrep, Checkov, Trivy, Grype. **Later:** ZAP, DefectDojo, GitHub Actions.
- Show actual installed versions only after `smoke-test.sh` passes.
- Be honest if builds/scans are still pending.

## Update 3 — Lab setup / first experiments

- Diagram Docker Compose: toolbox + isolated Flask app.
- Present `docker compose ps`, Nmap port-5000 scan, Wireshark capture, and first vulnerability scanner JSON summary.
- Explain what each scanner is expected to detect and distinguish predictions from verified matches.
- Challenge: storing images, downloading vulnerability databases, and managing Linux capabilities.
- Next: scan one saved container image with Trivy and Grype, remediate, re-scan.

## Experimental research questions

1. Which seeded flaws are reliably discovered by each corresponding tool?
2. How much do Trivy/Grype vulnerability findings overlap on an identical image archive?
3. What changes after removing hardcoded credentials, using a non-root USER, and patching dependencies?

Keep a clear methodology: same sample code, scanner version, DB date, image digest, commands, and severity category for baseline and re-scan.
