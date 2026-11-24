#!/usr/bin/env python3
"""Parse Semgrep, Trivy, and Grype reports with high/critical gate evaluation."""
from __future__ import annotations

import argparse
import json
from pathlib import Path
from typing import Dict, List, Tuple

SEVERITIES = ("critical", "high", "medium", "low", "unknown")


def _load_json(path: Path):
    if not path.exists() or path.stat().st_size == 0:
        raise FileNotFoundError(f"missing or empty report: {path}")
    with path.open("r", encoding="utf-8") as f:
        return json.load(f)


def _severity_bucket(value: str) -> str:
    sev = (value or "unknown").strip().lower()
    if sev in SEVERITIES:
        return sev
    return "unknown"


def parse_semgrep(path: Path) -> Dict[str, int]:
    data = _load_json(path)
    counts = {k: 0 for k in SEVERITIES}
    for result in data.get("results", []):
        meta = result.get("extra", {}).get("metadata", {}) or {}
        security_severity = _severity_bucket(str(meta.get("security-severity", "")).split(":", 1)[0])
        if security_severity != "unknown":
            counts[security_severity] += 1
            continue

        semgrep_sev = str(result.get("extra", {}).get("severity", "")).upper()
        if semgrep_sev == "ERROR":
            counts["high"] += 1
        elif semgrep_sev == "WARNING":
            counts["medium"] += 1
        elif semgrep_sev == "INFO":
            counts["low"] += 1
        else:
            counts["unknown"] += 1
    return counts


def parse_trivy(path: Path) -> Dict[str, int]:
    data = _load_json(path)
    counts = {k: 0 for k in SEVERITIES}
    for result in data.get("Results", []) or []:
        for vuln in result.get("Vulnerabilities", []) or []:
            counts[_severity_bucket(vuln.get("Severity", "unknown"))] += 1
    return counts


def parse_grype(path: Path) -> Dict[str, int]:
    data = _load_json(path)
    counts = {k: 0 for k in SEVERITIES}
    for match in data.get("matches", []) or []:
        vuln = match.get("vulnerability", {}) or {}
        counts[_severity_bucket(vuln.get("severity", "unknown"))] += 1
    return counts


def as_rows(tool: str, counts: Dict[str, int]) -> List[Tuple[str, str, int]]:
    return [(tool, sev, counts[sev]) for sev in SEVERITIES]


def gate_failed(counts: Dict[str, int]) -> bool:
    return (counts.get("critical", 0) + counts.get("high", 0)) > 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Evaluate scanner reports for high/critical policy gates.")
    parser.add_argument("--semgrep-json", type=Path)
    parser.add_argument("--trivy-json", type=Path)
    parser.add_argument("--grype-json", type=Path)
    parser.add_argument("--summary-json", type=Path, required=True)
    parser.add_argument("--summary-csv", type=Path, required=True)
    args = parser.parse_args()

    tool_counts = {}
    errors: List[str] = []
    for name, fn, report_path in (
        ("semgrep", parse_semgrep, args.semgrep_json),
        ("trivy", parse_trivy, args.trivy_json),
        ("grype", parse_grype, args.grype_json),
    ):
        if report_path is None:
            continue
        try:
            tool_counts[name] = fn(report_path)
        except Exception as exc:  # noqa: BLE001
            errors.append(f"{name}: {exc}")

    if not tool_counts:
        errors.append("no scanner reports were provided")

    failed_tools = [name for name, counts in tool_counts.items() if gate_failed(counts)]
    overall_gate_failed = len(failed_tools) > 0
    payload = {
        "policy": "block on high or critical",
        "tools": tool_counts,
        "failed_tools": failed_tools,
        "gate_failed": overall_gate_failed,
        "errors": errors,
    }
    args.summary_json.parent.mkdir(parents=True, exist_ok=True)
    args.summary_json.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")

    args.summary_csv.parent.mkdir(parents=True, exist_ok=True)
    lines = ["tool,severity,count"]
    for tool, counts in tool_counts.items():
        for _, sev, count in as_rows(tool, counts):
            lines.append(f"{tool},{sev},{count}")
    args.summary_csv.write_text("\n".join(lines) + "\n", encoding="utf-8")

    if errors:
        for err in errors:
            print(f"ERROR: {err}")
        return 2

    if overall_gate_failed:
        print("Gate result: FAIL (high/critical findings detected)")
        return 1

    print("Gate result: PASS (no high/critical findings)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
