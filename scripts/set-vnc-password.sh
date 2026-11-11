#!/usr/bin/env bash
# Run on the Ubuntu WSL HOST from the project root, not inside Docker.
set -euo pipefail
cd "$(dirname "$0")/.."
umask 077
mkdir -p .secrets
chmod 0700 .secrets

printf 'Choose a LOCAL LAB VNC password (6-8 printable ASCII characters).\n'
printf 'TigerVNC VncAuth uses at most 8 characters. Do not reuse a real password.\n'
read -r -s -p 'New password: ' pw
printf '\n'
if [[ ! "$pw" =~ ^[\!-~]{6,8}$ ]]; then
  echo 'ERROR: Password must contain 6-8 printable ASCII characters without spaces.' >&2
  exit 1
fi
read -r -s -p 'Confirm password: ' confirm
printf '\n'
if [[ "$pw" != "$confirm" ]]; then
  echo 'ERROR: Passwords did not match.' >&2
  exit 1
fi
printf '%s\n' "$pw" > .secrets/vnc_password
chmod 0600 .secrets/vnc_password
unset pw confirm
printf 'VNC password saved in .secrets/vnc_password (gitignored).\n'
