#!/usr/bin/env python3
"""Export markdown report to a paginated PDF using matplotlib (fallback renderer)."""
from __future__ import annotations

import textwrap
from pathlib import Path

import matplotlib.pyplot as plt
from matplotlib.backends.backend_pdf import PdfPages
import matplotlib.image as mpimg


ROOT = Path(__file__).resolve().parents[1]
MD_PATH = ROOT / "docs" / "IEEE_Final_Report.md"
PDF_PATH = ROOT / "docs" / "IEEE_Final_Report.pdf"

FIGURES = [
    ROOT / "results" / "report-assets" / "baseline-findings-by-scanner.png",
    ROOT / "results" / "report-assets" / "baseline-trivy-severity.png",
    ROOT / "results" / "report-assets" / "validation-status-before-after.png",
]


def markdown_to_lines(text: str):
    lines = []
    for raw in text.splitlines():
        if raw.startswith("```"):
            lines.append(raw)
            continue
        if not raw.strip():
            lines.append("")
            continue
        wrap_width = 105
        if raw.startswith("#"):
            wrap_width = 90
        wrapped = textwrap.wrap(raw, width=wrap_width, break_long_words=False, break_on_hyphens=False)
        if not wrapped:
            lines.append("")
        else:
            lines.extend(wrapped)
    return lines


def build_pdf():
    text = MD_PATH.read_text(encoding="utf-8")
    lines = markdown_to_lines(text)

    page_size = (8.27, 11.69)  # A4 portrait
    line_height = 0.0175
    y_top = 0.95
    y_bottom = 0.06

    page_count = 0
    with PdfPages(PDF_PATH) as pdf:
        idx = 0
        while idx < len(lines):
            fig = plt.figure(figsize=page_size)
            ax = fig.add_axes([0, 0, 1, 1])
            ax.axis("off")
            y = y_top

            while idx < len(lines) and y > y_bottom:
                line = lines[idx]
                if line.startswith("# "):
                    ax.text(0.06, y, line[2:], fontsize=14, fontweight="bold", va="top", family="serif")
                elif line.startswith("## "):
                    ax.text(0.06, y, line[3:], fontsize=12, fontweight="bold", va="top", family="serif")
                elif line.startswith("### "):
                    ax.text(0.06, y, line[4:], fontsize=11, fontweight="bold", va="top", family="serif")
                else:
                    ax.text(0.06, y, line, fontsize=9.5, va="top", family="serif")
                y -= line_height
                idx += 1
            page_count += 1
            ax.text(0.5, 0.02, f"Page {page_count}", fontsize=8, ha="center", family="serif")
            pdf.savefig(fig)
            plt.close(fig)

        for figure_path in FIGURES:
            if not figure_path.exists():
                continue
            img = mpimg.imread(str(figure_path))
            fig = plt.figure(figsize=page_size)
            ax = fig.add_axes([0.07, 0.12, 0.86, 0.78])
            ax.imshow(img)
            ax.axis("off")
            cap = f"Figure: {figure_path.name}"
            fig.text(0.5, 0.06, cap, ha="center", fontsize=10, family="serif")
            page_count += 1
            fig.text(0.5, 0.02, f"Page {page_count}", fontsize=8, ha="center", family="serif")
            pdf.savefig(fig)
            plt.close(fig)

    return page_count


if __name__ == "__main__":
    total_pages = build_pdf()
    print(f"Wrote: {PDF_PATH}")
    print(f"Total pages: {total_pages}")
