#!/usr/bin/env python3
"""Generate report-ready tables/charts from existing measured evidence."""
from __future__ import annotations

import csv
import json
from collections import Counter
from pathlib import Path

import matplotlib.pyplot as plt


ROOT = Path(__file__).resolve().parents[1]
RESULTS = ROOT / "results"
OUT = RESULTS / "report-assets"
OUT.mkdir(parents=True, exist_ok=True)


def load_json(path: Path):
    with path.open("r", encoding="utf-8") as f:
        return json.load(f)


def write_csv(path: Path, rows, header):
    with path.open("w", encoding="utf-8", newline="") as f:
        w = csv.writer(f)
        w.writerow(header)
        for row in rows:
            w.writerow(row)


def summarize_baseline():
    trivy = load_json(RESULTS / "trivy-fs.json")
    grype = load_json(RESULTS / "grype-fs.json")
    semgrep = load_json(RESULTS / "semgrep.json")
    checkov = load_json(RESULTS / "checkov.json")
    gitleaks = load_json(RESULTS / "gitleaks.json")

    trivy_sev = Counter()
    trivy_pkg = Counter()
    for r in trivy.get("Results", []) or []:
        for v in r.get("Vulnerabilities", []) or []:
            trivy_sev[v.get("Severity", "UNKNOWN").upper()] += 1
            trivy_pkg[v.get("PkgName", "unknown")] += 1

    grype_sev = Counter()
    for m in grype.get("matches", []) or []:
        grype_sev[str(m.get("vulnerability", {}).get("severity", "Unknown")).upper()] += 1

    checkov_failed = sum(
        len((s or {}).get("results", {}).get("failed_checks", []) or [])
        for s in (checkov if isinstance(checkov, list) else [checkov])
    )
    checkov_ids = [
        (c.get("check_id"), c.get("check_name"))
        for s in (checkov if isinstance(checkov, list) else [checkov])
        for c in (s.get("results", {}).get("failed_checks", []) or [])
    ]

    summary_rows = [
        ("gitleaks", len(gitleaks) if isinstance(gitleaks, list) else 0),
        ("semgrep", len(semgrep.get("results", []) or [])),
        ("checkov", checkov_failed),
        ("trivy-fs", sum(trivy_sev.values())),
        ("grype-fs", sum(grype_sev.values())),
    ]
    write_csv(OUT / "baseline_tool_totals.csv", summary_rows, ["tool", "finding_count"])

    sev_rows = sorted(trivy_sev.items(), key=lambda x: x[0])
    write_csv(OUT / "baseline_trivy_severity.csv", sev_rows, ["severity", "count"])
    sev_rows_grype = sorted(grype_sev.items(), key=lambda x: x[0])
    write_csv(OUT / "baseline_grype_severity.csv", sev_rows_grype, ["severity", "count"])
    write_csv(OUT / "checkov_failed_checks.csv", checkov_ids, ["check_id", "check_name"])

    tracked_pkgs = ["Flask", "Werkzeug", "requests", "urllib3"]
    pkg_rows = []
    for pkg in tracked_pkgs:
        total = 0
        for key, count in trivy_pkg.items():
            if key.lower() == pkg.lower():
                total += count
        pkg_rows.append((pkg, total))
    write_csv(OUT / "tracked_dependency_cve_counts.csv", pkg_rows, ["package", "baseline_cves"])

    # Chart 1: baseline totals by scanner
    labels = [r[0] for r in summary_rows]
    vals = [r[1] for r in summary_rows]
    plt.figure(figsize=(8, 4.5))
    bars = plt.bar(labels, vals)
    plt.title("Baseline findings by scanner (measured)")
    plt.ylabel("Findings")
    plt.xticks(rotation=20, ha="right")
    for b, v in zip(bars, vals):
        plt.text(b.get_x() + b.get_width() / 2, v + 0.5, str(v), ha="center", va="bottom", fontsize=8)
    plt.tight_layout()
    plt.savefig(OUT / "baseline-findings-by-scanner.png", dpi=200)
    plt.close()

    # Chart 2: Trivy severity distribution
    sev_order = ["CRITICAL", "HIGH", "MEDIUM", "LOW", "UNKNOWN"]
    tvals = [trivy_sev.get(s, 0) for s in sev_order]
    plt.figure(figsize=(7.5, 4.2))
    bars = plt.bar(sev_order, tvals)
    plt.title("Baseline Trivy filesystem severity distribution")
    plt.ylabel("Vulnerabilities")
    for b, v in zip(bars, tvals):
        plt.text(b.get_x() + b.get_width() / 2, v + 0.3, str(v), ha="center", va="bottom", fontsize=8)
    plt.tight_layout()
    plt.savefig(OUT / "baseline-trivy-severity.png", dpi=200)
    plt.close()

    # Chart 3: before/after execution status (after is pending, not fabricated)
    stages = ["Baseline gate", "Remediated gate", "ZAP baseline", "CI workflow run", "DefectDojo import"]
    status = [1, 0, 0, 0, 0]  # 1=measured complete, 0=pending/blocked
    plt.figure(figsize=(8.5, 4.5))
    colors = ["#2ca02c" if s == 1 else "#ff7f0e" for s in status]
    bars = plt.bar(stages, status, color=colors)
    plt.ylim(0, 1.2)
    plt.title("Before/after validation execution status")
    plt.ylabel("State")
    plt.yticks([0, 1], ["Pending/Blocked", "Measured"])
    plt.xticks(rotation=20, ha="right")
    for b, s in zip(bars, status):
        lbl = "Measured" if s == 1 else "Pending"
        plt.text(b.get_x() + b.get_width() / 2, s + 0.04, lbl, ha="center", va="bottom", fontsize=8)
    plt.tight_layout()
    plt.savefig(OUT / "validation-status-before-after.png", dpi=200)
    plt.close()

    (OUT / "generation-notes.txt").write_text(
        "All values were generated from existing files under results/.\n"
        "No remediated rescans or ZAP reruns were executed in this environment.\n",
        encoding="utf-8",
    )


if __name__ == "__main__":
    summarize_baseline()
    print(f"Report assets generated in: {OUT}")
