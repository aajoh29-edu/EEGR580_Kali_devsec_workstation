#!/usr/bin/env bash
set -euo pipefail

secret=/run/secrets/vnc_password
if [[ ! -r "$secret" ]]; then
  echo 'ERROR: VNC password secret missing. Run bash scripts/set-vnc-password.sh on the WSL host first.' >&2
  exit 1
fi

password="$(tr -d '\r\n' < "$secret")"
if [[ ${#password} -lt 6 || ${#password} -gt 8 ]]; then
  echo 'ERROR: Use a 6-to-8-character VNC password. Only the first 8 are meaningful.' >&2
  exit 1
fi
unset password

home=/home/kali
config="$home/.config/tigervnc"
install -d -m 0700 -o kali -g kali "$config"
install -m 0755 -o kali -g kali /opt/eegr580/xstartup "$config/xstartup"
umask 077
vncpasswd_binary="$(command -v tigervncpasswd || command -v vncpasswd)"
"$vncpasswd_binary" -f < "$secret" > "$config/passwd"
chown kali:kali "$config/passwd"
chmod 0600 "$config/passwd"

install -d -m 0755 -o kali -g kali "$home/Desktop"
cat > "$home/Desktop/EEGR580-Lab-Target.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=EEGR 580 Flask Lab
Comment=Open the internal classroom test application
Exec=firefox-esr http://app:5000/
Icon=web-browser
Terminal=false
Categories=Network;
DESKTOP
cat > "$home/Desktop/EEGR580-Wireshark.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Wireshark
Comment=Open Wireshark (PCAP analysis)
Exec=wireshark
Icon=wireshark
Terminal=false
Categories=Network;
DESKTOP
chmod 0755 "$home/Desktop/"*.desktop
chown kali:kali "$home/Desktop/"*.desktop

runuser -u kali -- env HOME="$home" USER=kali \
  tigervncserver :1 -localhost yes -SecurityTypes VncAuth \
  -PasswordFile "$config/passwd" \
  -geometry "${VNC_GEOMETRY:-1440x900}" -depth 24 \
  -xstartup "$config/xstartup" -desktop EEGR580-Kali

ready=0
for i in $(seq 1 30); do
  if (echo > /dev/tcp/127.0.0.1/5901) >/dev/null 2>&1; then
    ready=1
    break
  fi
  sleep 1
done
if [[ $ready != 1 ]]; then
  echo 'ERROR: VNC did not start; inspect docker compose logs toolbox.' >&2
  exit 1
fi

echo 'Kali XFCE desktop is ready at http://127.0.0.1:6080/vnc.html'
echo 'NoVNC listens inside the container; Compose publishes only Windows localhost:6080.'

rdp_secret=/run/secrets/rdp_password
if [[ ! -e "$rdp_secret" ]]; then
  exec websockify --web /usr/share/novnc 0.0.0.0:6080 127.0.0.1:5901
fi
if [[ ! -r "$rdp_secret" ]]; then
  echo 'ERROR: RDP password secret is not readable.' >&2
  exit 1
fi
rdp_password="$(cat "$rdp_secret")"
export LC_ALL=C
if [[ ! "$rdp_password" =~ ^[\!-9\;-~]{12,128}$ ]]; then
  echo 'ERROR: RDP password must be 12-128 printable ASCII characters without spaces or colons.' >&2
  exit 1
fi
printf 'kali:%s\n' "$rdp_password" | chpasswd
unset rdp_password

install -d -m 0755 /run/xrdp
openssl req -x509 -newkey rsa:2048 -nodes -days 365 \
  -subj '/CN=localhost' -keyout /run/xrdp/key.pem -out /run/xrdp/cert.pem
chown xrdp:xrdp /run/xrdp/key.pem /run/xrdp/cert.pem
chmod 0600 /run/xrdp/key.pem /run/xrdp/cert.pem

xrdp-sesman --nodaemon &
sesman_pid=$!
xrdp --nodaemon &
xrdp_pid=$!
websockify --web /usr/share/novnc 0.0.0.0:6080 127.0.0.1:5901 &
websockify_pid=$!
trap 'kill "$sesman_pid" "$xrdp_pid" "$websockify_pid" 2>/dev/null || true' EXIT

for i in $(seq 1 30); do
  if (echo > /dev/tcp/127.0.0.1/3389) >/dev/null 2>&1; then
    echo 'RDP is ready on localhost:3389; log in as kali.'
    break
  fi
  if ! kill -0 "$sesman_pid" "$xrdp_pid" "$websockify_pid" 2>/dev/null; then
    echo 'ERROR: A desktop service exited during startup; inspect docker compose logs toolbox.' >&2
    exit 1
  fi
  if [[ $i == 30 ]]; then
    echo 'ERROR: xrdp did not start; inspect docker compose logs toolbox and /var/log/xrdp*.log.' >&2
    exit 1
  fi
  sleep 1
done

if wait -n "$sesman_pid" "$xrdp_pid" "$websockify_pid"; then
  echo 'ERROR: A desktop service exited unexpectedly.' >&2
  exit 1
else
  status=$?
  echo "ERROR: A desktop service exited unexpectedly (status $status)." >&2
  exit "$status"
fi