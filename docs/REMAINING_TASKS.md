# REMAINING_TASKS

## Pending execution tasks

1. Run full before/after evidence pipeline:
   - `bash scripts/run-security-demo.sh`
2. Run ZAP baseline:
   - `bash scripts/run-zap-baseline.sh`
3. Validate GitHub Actions run and artifact upload:
   - `.github/workflows/security-gates.yml`
4. Validate DefectDojo import if service is available:
   - `python3 scripts/import-defectdojo.py --engagement-id <id> --reports-dir <dir>`

## Pending evidence tasks

1. Capture:
   - scanner versions
   - DB update timestamps
   - image digest(s)
   - gate pass/fail terminal output
2. Populate final remediation table with scanner-backed before/after findings.
3. Update CVE accounting against the previously cited 23 findings using actual reports.
4. Replace report "pending" execution status chart entries with measured remediated/ZAP/CI/DefectDojo outputs.

## Pending academic/report tasks

1. Update final report with post-remediation measured results once Docker/CI execution is available.
2. Add screenshot evidence from CI run and optional DefectDojo UI import confirmation.
3. Verify final reference metadata against instructor-required template format at submission time.

## Next execution priority

1. Gate validation + comparison
2. ZAP evidence
3. CI run evidence
4. DefectDojo evidence
5. Final report evidence refresh
