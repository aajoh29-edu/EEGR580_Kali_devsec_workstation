#!/usr/bin/env python3
"""Compare baseline vs remediated Semgrep/Trivy/Grype findings."""
from __future__ import annotations

import argparse
import csv
import json
from collections import Counter
from pathlib import Path
from typing import Dict, Iterable, List, Set, Tuple


def load_json(path: Path):
    if not path.exists() or path.stat().st_size == 0:
        raise FileNotFoundError(f"missing report: {path}")
    with path.open("r", encoding="utf-8") as f:
        return json.load(f)


def semgrep_findings(path: Path) -> Set[str]:
    data = load_json(path)
    findings = set()
    for item in data.get("results", []):
        rule = item.get("check_id", "unknown-rule")
        file_path = item.get("path", "unknown-file")
        findings.add(f"{rule}|{file_path}")
    return findings


def trivy_findings(path: Path) -> Set[str]:
    data = load_json(path)
    findings = set()
    for result in data.get("Results", []) or []:
        target = result.get("Target", "unknown-target")
        for vuln in result.get("Vulnerabilities", []) or []:
            cve = vuln.get("VulnerabilityID", "unknown-cve")
            pkg = vuln.get("PkgName", "unknown-pkg")
            ver = vuln.get("InstalledVersion", "unknown-version")
            findings.add(f"{cve}|{pkg}|{ver}|{target}")
    return findings


def grype_findings(path: Path) -> Set[str]:
    data = load_json(path)
    findings = set()
    for match in data.get("matches", []) or []:
        vuln = match.get("vulnerability", {}) or {}
        artifact = match.get("artifact", {}) or {}
        cve = vuln.get("id", "unknown-cve")
        pkg = artifact.get("name", "unknown-pkg")
        ver = artifact.get("version", "unknown-version")
        findings.add(f"{cve}|{pkg}|{ver}")
    return findings


def normalize_count(items: Iterable[str]) -> Dict[str, int]:
    c = Counter()
    for entry in items:
        c[entry.split("|", 1)[0]] += 1
    return dict(c)


def compare(before: Set[str], after: Set[str]) -> Tuple[Set[str], Set[str], Set[str]]:
    resolved = before - after
    persisting = before & after
    introduced = after - before
    return resolved, persisting, introduced


def write_csv(path: Path, rows: List[Dict[str, str]]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    if not rows:
        path.write_text("category,value\n", encoding="utf-8")
        return
    fields = list(rows[0].keys())
    with path.open("w", encoding="utf-8", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=fields)
        writer.writeheader()
        writer.writerows(rows)


def main() -> int:
    parser = argparse.ArgumentParser(description="Compare baseline and remediated scan outputs.")
    parser.add_argument("--baseline-dir", type=Path, required=True)
    parser.add_argument("--remediated-dir", type=Path, required=True)
    parser.add_argument("--out-dir", type=Path, required=True)
    args = parser.parse_args()

    scanners = {
        "semgrep": semgrep_findings,
        "trivy": trivy_findings,
        "grype": grype_findings,
    }
    report_names = {
        "semgrep": "semgrep.json",
        "trivy": "trivy-image.json",
        "grype": "grype-image.json",
    }

    summary = {"scanners": {}}
    markdown_lines = [
        "# Security Findings Comparison",
        "",
        "| Scanner | Baseline Findings | Remediated Findings | Resolved | Persisting | New |",
        "|---|---:|---:|---:|---:|---:|",
    ]
    csv_rows: List[Dict[str, str]] = []

    for scanner, parser_fn in scanners.items():
        baseline_path = args.baseline_dir / report_names[scanner]
        remediated_path = args.remediated_dir / report_names[scanner]
        before = parser_fn(baseline_path)
        after = parser_fn(remediated_path)
        resolved, persisting, introduced = compare(before, after)

        summary["scanners"][scanner] = {
            "baseline_total": len(before),
            "remediated_total": len(after),
            "resolved": len(resolved),
            "persisting": len(persisting),
            "introduced": len(introduced),
            "baseline_id_counts": normalize_count(before),
            "remediated_id_counts": normalize_count(after),
        }
        markdown_lines.append(
            f"| {scanner} | {len(before)} | {len(after)} | {len(resolved)} | {len(persisting)} | {len(introduced)} |"
        )
        csv_rows.extend(
            [
                {"scanner": scanner, "metric": "baseline_total", "value": str(len(before))},
                {"scanner": scanner, "metric": "remediated_total", "value": str(len(after))},
                {"scanner": scanner, "metric": "resolved", "value": str(len(resolved))},
                {"scanner": scanner, "metric": "persisting", "value": str(len(persisting))},
                {"scanner": scanner, "metric": "introduced", "value": str(len(introduced))},
            ]
        )

    baseline_cve_ids = set()
    remediated_cve_ids = set()
    for scanner_name in ("trivy", "grype"):
        baseline_counts = summary["scanners"].get(scanner_name, {}).get("baseline_id_counts", {})
        remediated_counts = summary["scanners"].get(scanner_name, {}).get("remediated_id_counts", {})
        baseline_cve_ids.update(k for k in baseline_counts.keys() if k.upper().startswith("CVE-"))
        remediated_cve_ids.update(k for k in remediated_counts.keys() if k.upper().startswith("CVE-"))
    resolved_cves = baseline_cve_ids - remediated_cve_ids
    remaining_cves = baseline_cve_ids & remediated_cve_ids
    summary["original_23_cves"] = {
        "baseline_cves_detected": len(baseline_cve_ids),
        "resolved_cves_detected": len(resolved_cves),
        "remaining_cves_detected": len(remaining_cves),
        "note": "Compare these counts with historical 23-CVE claim using actual baseline reports.",
    }

    args.out_dir.mkdir(parents=True, exist_ok=True)
    (args.out_dir / "comparison.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")
    (args.out_dir / "comparison.md").write_text("\n".join(markdown_lines) + "\n", encoding="utf-8")
    write_csv(args.out_dir / "comparison.csv", csv_rows)
    print(f"Wrote {args.out_dir / 'comparison.json'}")
    print(f"Wrote {args.out_dir / 'comparison.md'}")
    print(f"Wrote {args.out_dir / 'comparison.csv'}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
