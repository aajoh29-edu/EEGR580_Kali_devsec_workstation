# EEGR 580-480 — Step-by-Step Kali Linux Graphical Workstation Guide

**Environment:** Windows 11 workstation → Ubuntu on WSL2 → Docker Desktop → Kali Linux GUI container (XFCE + TigerVNC + noVNC) → deliberately vulnerable Flask target.

**Goal:** Launch a graphical Kali workstation from your Windows browser while keeping Kali, Nmap, Wireshark/TShark, Gitleaks, Semgrep, Checkov, Trivy, Grype, and OWASP ZAP in Docker. Collect reproducible screenshots, PCAPs, and JSON reports for weekly EEGR 580 presentations.

## 0. What's in the project?

| Item | Function |
|---|---|
| `Dockerfile.toolbox` | Builds Kali and installs all command-line scanners, XFCE, Firefox, Wireshark GUI, TigerVNC, noVNC |
| `compose.yaml` | Launches `toolbox` and `app` containers, defines networking, persistent volumes, secret and localhost-only GUI port |
| `gui/start-desktop.sh` | Configures VNC authentication and launches GUI processes |
| `gui/xstartup` | Starts the XFCE desktop session as the `kali` user |
| `scripts/set-vnc-password.sh` | Creates local-only lab VNC password file (not committed to Git) |
| `scripts/smoke-test.sh` | Checks CLI scanners, GUI components, and reachability of Flask |
| `scripts/network-lab.sh` | Performs local Nmap scan + captures HTTP packets using TShark |
| `scripts/scan-source.sh` | Writes scanner JSON output and logs to `results/` |
| `app/` | Intentionally vulnerable Flask training app, **no host port published** |

**Limits:** This is a graphical **container**, not a full OS VM. `systemctl` and direct Wi-Fi adapter access are not expected to work. GUI is served by unencrypted HTTP + legacy VNC authentication and is intended **for localhost only**.

## 1. Windows prerequisites

1. Open **Docker Desktop** and confirm it is running and in **Linux containers** mode.
2. Enable **Settings -> General -> Use the WSL 2 based engine** (if offered).
3. Enable **Settings -> Resources -> WSL Integration -> Ubuntu** (your actual distribution).
4. Open **Ubuntu** (WSL) via Windows Terminal. Do **not** install the scanner packages on Windows or in Ubuntu; they belong inside Kali.
5. Confirm tools on WSL:

```bash
wsl.exe --status 2>/dev/null || true # informational; if this is unavailable, continue
uname -a
docker version
docker compose version
docker run --rm hello-world
```

If Docker commands say `Cannot connect to Docker daemon`, restart Docker Desktop and enable the Ubuntu WSL integration; do not install a competing Docker daemon in WSL.

2. In Ubuntu/WSL:

```bash
cd /mnt/d/EEGR580_Kali_GUI_Workstation
ls compose.yaml Dockerfile.toolbox gui/start-desktop.sh
```

3. Recommended for improved Docker bind mount speed, Linux ownership and secret-file permissions: copy to Linux home and work there instead:

```bash
mkdir -p ~/projects
cp -a /mnt/d/EEGR580_Kali_GUI_Workstation ~/projects/
cd ~/projects/EEGR580_Kali_GUI_Workstation
pwd
```

**Important:** Run all `docker compose` commands from the directory holding `compose.yaml`.

## 3. Create the local VNC password (mandatory)

```bash
bash scripts/set-vnc-password.sh
ls -l .secrets/vnc_password
```

Choose **6-8 printable ASCII characters** that you do not use anywhere else. Enter the same password twice. The password is held in `.secrets/vnc_password` and referenced as a Docker Compose secret. **TigerVNC VncAuth uses only eight meaningful password characters, and noVNC is served over HTTP:** keep `6080` bound to localhost and do not expose it through a tunnel or external network. This is not hardened enterprise remote access.

If you wish to rotate the password later, run `bash scripts/set-vnc-password.sh` again then `docker compose up -d --force-recreate toolbox`.

## 4. Validate, build, and start the lab

```bash
# View exact Compose service names (toolbox, app)
docker compose config --services

# Validate the compose.yaml configuration
docker compose config --quiet

# Build Kali toolbox and Flask target with their Dockerfiles
docker compose build --pull --progress=plain

# Launch the two services
docker compose up -d

# Check that BOTH show Up
docker compose ps -a

# Check the GUI listener from WSL
curl -I http://127.0.0.1:6080/vnc.html
```

**Expected:** Two Compose services named `toolbox` and `app`. The `toolbox` container remains running with `websockify` as its foreground process. The browser HTTP check should return a successful response such as `HTTP/1.1 200 OK`. The target app port 5000 is not published to Windows.

If you want only one build-and-start command after the password step:

```bash
docker compose up -d --build
```

The Kali base image and many scanner dependencies make the first build substantially larger than a simple Flask image. It needs Internet access. Docker Desktop memory of approximately 10–12 GB and available disk space of 20–30 GB are reasonable initial planning allocations, not tested minimums.

## 5. Launch the Kali GUI on Windows

### Option A: Windows Remote Desktop from the command line

Keep the VNC password from Step 3, then create a separate password for the `kali` Linux account and enable xrdp:

```bash
bash scripts/set-rdp-password.sh
docker compose -f compose.yaml -f compose.xrdp.yaml up -d --build
mstsc.exe /v:127.0.0.1:3389
```

Accept the local self-signed certificate if prompted; it is regenerated when the container starts. If the connection is refused, wait for startup and retry. At the xrdp login choose **Xorg**, username `kali`, and the RDP password. This is a separate XFCE session from noVNC; both sessions share the same home directory and project files. Use both Compose `-f` options on subsequent `up` commands to keep xrdp enabled. To change the password, rerun the password script and recreate the toolbox with the same Compose files.

The RDP password is stored in gitignored `.secrets/rdp_password` and becomes the container's `kali` account password. Use a unique lab-only password. Port 3389 is bound to localhost; do not expose it on a network.

### Option B: Browser

1. Open **Microsoft Edge** or **Google Chrome** on Windows.
2. Navigate to **http://127.0.0.1:6080/vnc.html** (or http://localhost:6080/vnc.html).
3. Select **Connect** in noVNC.
4. When prompted, type your **VNC password** from Step 3. There is **no separate Kali desktop login**.
5. You should see an XFCE desktop, taskbar, and application menu.
6. Open **Applications -> Terminal Emulator** (or use the terminal launcher on the desktop).
7. In the Kali graphical terminal, run:

```bash
cat /etc/os-release
# PRETTY_NAME="Kali GNU/Linux Rolling"
# NAME="Kali GNU/Linux"
# VERSION_ID="2026.3"
# VERSION="2026.3"
# VERSION_CODENAME=kali-rolling
# ID=kali
# ID_LIKE=debian
# HOME_URL="https://www.kali.org/"
# SUPPORT_URL="https://forums.kali.org/"
# BUG_REPORT_URL="https://bugs.kali.org/"
# ANSI_COLOR="1;31"
whoami          # should be kali inside the desktop session
nmap --version | head -1 # Nmap version 7.991 (https://nmap.org)
gitleaks version
semgrep --version # 1.185.0
checkov --version  # 3.4.3
trivy --version # Version: dev
grype version 
# Application:         grype
# Version:             0.121.3
# BuildDate:           2026-11-09T15:11:52Z
# GitCommit:           cd1f23eb50dfb52647090158f453c7359172591f
# GitDescription:      v0.121.3
# Platform:            linux/amd64
# GoVersion:           go1.27.3
# Compiler:            gc
# Syft Version:        v1.57.1
# Supported DB Schema: 6
wireshark --version | head -1 # Wireshark 4.6.9
```

## 6. Open the intentionally vulnerable Flask app within Kali

Open **Firefox** on the Kali desktop and visit:

# Enter for actual IP address of container
 docker compose exec -T toolbox getent hosts app
`http://app:5000/`


The Flask container is intentionally isolated behind Docker's `lab_net` network and does **not** publish port 5000 to Windows. `localhost` inside Kali refers to the Kali container, not the Flask application. `app` is the internal Docker Compose DNS name.

Alternatively run from WSL:

```bash
docker compose exec -T toolbox curl -fsS http://app:5000/health
```

Expected JSON has a health/status field. If you get DNS or connection failures, inspect `docker compose ps -a` and `docker compose logs app`.

## 7. Verify tools and save evidence

From your **WSL host terminal** in the project folder:

```bash
docker compose exec -T toolbox bash /workspace/scripts/smoke-test.sh
cat results/versions.txt
```

Create baseline results:

```bash
docker compose exec -T toolbox bash /workspace/scripts/scan-source.sh
ls -lh results/
cat results/scan-exit-codes.csv
```

The source scanner reports are saved as JSON. Remember that `exit 1` can be a legitimate "findings detected" exit status for some scanners, but may also mean a failure; review the corresponding stderr logs and JSON report before making claims.

## 8. Nmap + Wireshark experiment and GUI screenshot

From the **WSL host**:

```bash
docker compose exec -T toolbox bash /workspace/scripts/network-lab.sh
cat results/nmap-app.txt
ls -lh results/flask-traffic.pcapng
cat results/http-packets.tsv
```

Now, from the **graphical Kali workstation**, open **Applications → Internet → Wireshark** (menu location can vary), or type this in its terminal:

```bash
wireshark /workspace/results/flask-traffic.pcapng
```

You can filter the capture with `tcp.port == 5000` or `http`. Save a real screenshot in `screenshots/` for your **Update 3: Lab Setup & First Experiments** slide. This approach uses TShark for capture and Wireshark GUI for analysis; the non-root GUI desktop may not have permission to capture packets directly. You do **not** need privileged Docker mode or `docker.sock` access for the experiment.

## 9. Image scanner comparison (optional next experiment)

On your WSL host:

```bash
docker compose build app
mkdir -p results
docker image save -o results/labapp-image.tar eegr580-vulnerable-flask:lab
docker compose exec -T toolbox bash /workspace/scripts/scan-image.sh
cat results/image-exit-codes.csv
```

This creates an archive of **your own training image**, so both Trivy and Grype test the exact same image. An archive is used rather than mounting Docker's highly privileged daemon socket into Kali.

## 10. Stop, restart, and preserve work

```bash
# Stop only this project's services; does not delete images, saved files or named volumes
docker compose down

# Restart with existing images
docker compose up -d

# Rebuild if Dockerfile.toolbox changes
docker compose up -d --build

# View logs in case the GUI fails
docker compose logs --tail=120 toolbox
```

**Do not run** `docker compose down -v` unless you are intentionally deleting named volumes, including your persistent Kali home directory.

## 11. Troubleshooting reference

| Symptom | Cause and remedy |
|---|---|
| `service "toolkbox" is not running` | Spelling mistake. Use **`toolbox`**, not `toolkbox`. Confirm names with `docker compose config --services`. |
| `service "toolbox" is not running` | Start it with `docker compose up -d`. Check `docker compose ps -a` and `docker compose logs --tail=100 toolbox`. |
| `no configuration file provided` | You are in the wrong directory. Run `pwd; ls compose.yaml`; then `cd` into the new GUI project. |
| `secret ... not found` or VNC password missing | Run `bash scripts/set-vnc-password.sh` from the **WSL host** before starting Compose. |
| `Cannot connect to Docker daemon` | Start Docker Desktop, enable Linux containers, and select WSL Integration for Ubuntu. |
| Browser won't load localhost:6080 | Run `docker compose ps -a`, inspect toolbox logs, and check port mapping `docker compose port toolbox 6080`. |
| `Bind for 127.0.0.1:6080 failed: port is already allocated` | Stop other service using that port, or map `127.0.0.1:6081:6080` in `compose.yaml` and browse to `localhost:6081/vnc.html`. |
| Password rejected | Re-run `scripts/set-vnc-password.sh`, then `docker compose up -d --force-recreate toolbox`. Only the first eight characters matter. |
| Black/gray desktop after logging in | Run `docker compose logs --tail=150 toolbox`. If XFCE exited, restart: `docker compose restart toolbox`. Check GUI log at `/home/kali/.config/tigervnc/` (path can vary). |
| Kali GUI shows a desktop but tools cannot write scan reports | Run scans via `docker compose exec -T toolbox ...` on WSL (default root session); desktop is non-root for safer use. The result files are readable in Wireshark. |
| Flask URL doesn't work on Windows browser | Intentional network isolation. Access `http://app:5000` **from Kali's Firefox**, not Windows. |
| Flask URL doesn't work inside Kali | Check `docker compose logs app`, verify both services share `lab_net`, run `docker compose exec toolbox curl http://app:5000/health`. |
| Wireshark GUI live capture permission denied | Generate PCAP with `network-lab.sh` through root exec and open it in GUI Wireshark. |
| Docker image build fails in `apt install` or `pip install` | Retry `docker compose build --pull --progress=plain toolbox`; read the **first** error line. Kali rolling packages and Python dependencies change over time. |
| Slow build under `/mnt/d` | Copy the GUI project to `~/projects/` in WSL native filesystem and rerun build. |
| `docker compose ps` does not show service | Check `docker compose config --services` and inspect current project path. |

## 12. EEGR 580 presentation evidence checklist

Use your five-slide weekly layout: Title, Progress, Tools in Action, Challenges, Next Steps. For Update 3, collect:

- Screenshot: `docker compose ps` showing both GUI toolbox and Flask app up.
- Screenshot: Kali XFCE desktop opened in Windows at localhost:6080.
- Screenshot: Kali graphical terminal showing scanner version checks.
- Screenshot: Nmap port 5000 result for `app`.
- Screenshot: Wireshark GUI with the captured Flask HTTP traffic.
- Evidence files: `results/versions.txt`, `results/nmap-app.txt`, `results/flask-traffic.pcapng`, and `results/*.json`.

Add the date, command, tool version, outcome, screenshot location, and lessons learned to `templates/tool-log.md`. Report only observations actually verified by your local experiments; this package has been static-checked, not Docker-executed in the authoring environment.

## 13. Security notes and documentation

- Keep ports `6080` (noVNC) and `5901` (VNC) off the public network; only Windows localhost `6080` is published. VNC server listens on its own container loopback, not host.
- VNC password protects the session, but legacy VNC authentication is not a strong security boundary; transport between browser and local noVNC uses HTTP, not TLS. Do not expose this service over a LAN/VPN or through an Internet reverse proxy.
- Training Flask application contains deliberate weaknesses; do not run it on a shared production network.
- Kali's Docker image is minimal and does not provide normal systemd boot services. Desktop session is started explicitly by TigerVNC.
- Official Kali container documentation: https://www.kali.org/docs/containers/official-kalilinux-docker-images/
- Kali container usage: https://www.kali.org/docs/containers/using-kali-docker-images/
- TigerVNC server documentation: https://manpages.debian.org/trixie/tigervnc-standalone-server/vncserver.1.en.html
- noVNC package: https://packages.debian.org/stable/novnc
