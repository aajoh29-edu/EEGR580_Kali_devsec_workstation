#!/usr/bin/env python3
"""Best-effort counts for academic comparison; does not fabricate findings."""
import json
from pathlib import Path
from datetime import datetime, timezone

root = Path('/workspace/results')

def read(name):
    p = root / name
    try:
        return json.loads(p.read_text()) if p.exists() and p.stat().st_size else None
    except (json.JSONDecodeError, OSError) as exc:
        print(f'{name}: invalid/unreadable JSON ({exc})')
        return None


def trivy_count(obj):
    vulnerabilities = secrets = misconfigs = 0
    if isinstance(obj, dict):
        for r in obj.get('Results', []) or []:
            vulnerabilities += len(r.get('Vulnerabilities') or [])
            secrets += len(r.get('Secrets') or [])
            misconfigs += len(r.get('Misconfigurations') or [])
    return f'CVEs={vulnerabilities}; secrets={secrets}; misconfigs={misconfigs}'

items = []
for name in ['gitleaks.json', 'semgrep.json', 'checkov.json',
             'trivy-fs.json', 'grype-fs.json', 'trivy-image.json', 'grype-image.json']:
    obj = read(name)
    if obj is None:
        continue
    if name.startswith('gitleaks'):
        result = f'leaks={len(obj)}' if isinstance(obj, list) else 'unrecognized schema'
    elif name.startswith('semgrep'):
        result = f'matches={len(obj.get("results", []))}' if isinstance(obj, dict) else 'unrecognized schema'
    elif name.startswith('checkov'):
        sections = obj if isinstance(obj, list) else [obj]
        result = f'failed_checks={sum(len((s or {}).get("results", {}).get("failed_checks", []) or []) for s in sections if isinstance(s, dict))}'
    elif name.startswith('trivy'):
        result = trivy_count(obj)
    else:
        result = f'vulnerability_matches={len(obj.get("matches", []))}' if isinstance(obj, dict) else 'unrecognized schema'
    items.append((name, result))

stamp = datetime.now(timezone.utc).isoformat()
lines = [f'EEGR 580 Security Findings Summary | UTC {stamp}',
         'NOTE: counts are raw findings, NOT normalized across scanners.']
for name, result in items:
    lines.append(f'{name}: {result}')
if not items:
    lines.append('No readable scanner reports found. Run scans first.')
print('\n'.join(lines))
(root / 'findings-summary.txt').write_text('\n'.join(lines)+'\n')
