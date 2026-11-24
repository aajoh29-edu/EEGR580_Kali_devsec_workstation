#!/usr/bin/env python3
"""Import scanner reports into DefectDojo using reimport flow."""
from __future__ import annotations

import argparse
import os
from pathlib import Path
import requests

PARSER_MAP = {
    "semgrep": "Semgrep JSON Report",
    "trivy": "Trivy Scan",
    "grype": "Anchore Grype",
    "gitleaks": "Gitleaks Scan",
    "checkov": "Checkov Report",
    "zap": "ZAP Scan",
}


def _env(name: str) -> str:
    value = os.environ.get(name, "").strip()
    if not value:
        raise RuntimeError(f"missing required environment variable: {name}")
    return value


def reimport_scan(base_url: str, token: str, engagement_id: int, scan_type: str, report_path: Path, minimum_severity: str) -> dict:
    endpoint = f"{base_url.rstrip('/')}/api/v2/reimport-scan/"
    headers = {"Authorization": f"Token {token}"}
    with report_path.open("rb") as f:
        files = {"file": (report_path.name, f, "application/json")}
        payload = {
            "engagement": engagement_id,
            "scan_type": scan_type,
            "minimum_severity": minimum_severity,
            "active": True,
            "verified": False,
            "close_old_findings": False,
            "push_to_jira": False,
            "auto_create_context": False,
        }
        resp = requests.post(endpoint, headers=headers, data=payload, files=files, timeout=120)
    resp.raise_for_status()
    return resp.json()


def main() -> int:
    parser = argparse.ArgumentParser(description="Import scan results into DefectDojo.")
    parser.add_argument("--engagement-id", type=int, required=True)
    parser.add_argument("--minimum-severity", default="Low")
    parser.add_argument("--reports-dir", type=Path, required=True, help="Directory containing scanner reports.")
    args = parser.parse_args()

    base_url = _env("DEFECTDOJO_URL")
    token = _env("DEFECTDOJO_TOKEN")

    imported = 0
    skipped = 0
    for scanner, parser_name in PARSER_MAP.items():
        candidates = sorted(args.reports_dir.rglob(f"{scanner}*.json"))
        if not candidates:
            skipped += 1
            print(f"SKIP {scanner}: no report found")
            continue
        latest = candidates[-1]
        try:
            result = reimport_scan(base_url, token, args.engagement_id, parser_name, latest, args.minimum_severity)
            imported += 1
            test = result.get("test") or "unknown"
            message = result.get("message") or "ok"
            print(f"OK {scanner}: test={test} message={message}")
        except Exception as exc:  # noqa: BLE001
            print(f"ERROR {scanner}: {exc}")

    print(f"Imported scanners: {imported}")
    print(f"Scanners without reports: {skipped}")
    return 0 if imported > 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
