#!/usr/bin/env bash
# Run on the Ubuntu WSL host from the project root.
set -euo pipefail
cd "$(dirname "$0")/.."
umask 077
mkdir -p .secrets
chmod 0700 .secrets
export LC_ALL=C

printf 'Choose a LOCAL LAB RDP password (12-128 printable ASCII characters, no spaces or colons).\n'
printf 'Use a unique password; this is also the kali Linux account password in the container.\n'
read -r -s -p 'New password: ' pw
printf '\n'
if [[ ! "$pw" =~ ^[\!-9\;-~]{12,128}$ ]]; then
  echo 'ERROR: Password must contain 12-128 printable ASCII characters without spaces or colons.' >&2
  exit 1
fi
read -r -s -p 'Confirm password: ' confirm
printf '\n'
if [[ "$pw" != "$confirm" ]]; then
  echo 'ERROR: Passwords did not match.' >&2
  exit 1
fi
printf '%s\n' "$pw" > .secrets/rdp_password
chmod 0600 .secrets/rdp_password
unset pw confirm
printf 'RDP password saved in .secrets/rdp_password (gitignored).\n'
