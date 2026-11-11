#!/usr/bin/env bash
# Use ONLY the isolated Compose service 'app' as the target.
set -u
mkdir -p /workspace/results
cd /workspace/results
printf 'Nmap scan started UTC %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
nmap -sT -sV --version-light -Pn -p 5000 app -oN nmap-app.txt > nmap.stdout.log 2> nmap.stderr.log
nmap_rc=$?
echo "Nmap exit: $nmap_rc"

# Choose the interface used to reach the isolated app, not the outbound update network.
target_ip="$(getent ahostsv4 app | awk 'NR==1{print $1}')"
auto_iface="$(ip route get "$target_ip" 2>/dev/null | sed -n 's/.* dev \([^ ]*\).*/\1/p' | head -n 1)"
iface="${CAPTURE_IFACE:-${auto_iface:-eth0}}"
echo "Target IP=$target_ip; capturing on $iface with TShark (Wireshark CLI)."
tshark -i "$iface" -f 'tcp port 5000' -a duration:12 \
  -w /workspace/results/flask-traffic.pcapng > tshark.stdout.log 2> tshark.stderr.log &
pid=$!
sleep 2
for n in 1 2 3 4 5; do
  curl --noproxy '*' --max-time 5 -fsS \
    "http://app:5000/echo?value=lab${n}" >> curl-http.log 2>> curl-errors.log || true
  echo >> curl-http.log
  sleep 1
done
wait "$pid"
cap_rc=$?
echo "TShark capture exit: $cap_rc"
if [[ -s flask-traffic.pcapng ]]; then
  tshark -r flask-traffic.pcapng -Y http -T fields \
    -e frame.number -e ip.src -e ip.dst -e http.request.method \
    -e http.request.uri -e http.response.code \
    > http-packets.tsv 2> http-parse.stderr.log || true
  echo 'Capture: results/flask-traffic.pcapng; packet summary: results/http-packets.tsv'
fi
exit "$((nmap_rc != 0 || cap_rc != 0))"
