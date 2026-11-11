#!/usr/bin/env bash
# Run from Ubuntu WSL host, inside the GUI project folder.
set -euo pipefail
cd "$(dirname "$0")/.."
printf '
Compose services:
'
docker compose config --services
printf '
Container state:
'
docker compose ps -a
printf '
Port mapping:
'
docker compose port toolbox 6080
printf '
Desktop page:
'
curl -sS -I --max-time 10 http://127.0.0.1:6080/vnc.html | head -n 6
printf '
Desktop startup logs:
'
docker compose logs --tail=35 toolbox
