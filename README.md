# EEGR 580-480 — Kali GUI Workstation + Containerized DevSecOps Security Lab

**Topic 22:** Container and DevSecOps Security  
**Student:** Aaron Johnson  
**Primary deliverables:** Update 2 (Background & Tool Selection), Update 3 (Lab Setup & First Experiments), and weekly Lab Notebook  
**Designed for:** Windows 11 + Docker Desktop (WSL2 backend) + Ubuntu WSL shell + VS Code + browser-based Kali XFCE desktop

> **Important:** This is an isolated classroom lab with deliberately insecure training software. Never publish the app to the Internet or use the sample credentials in real systems. Only scan this project's own containers. The findings tables are placeholders until you run and verify the scans.

## What is containerized?

- **Kali GUI toolbox container:** Kali Linux XFCE desktop, Firefox, Wireshark GUI and CLI (`tshark`), Nmap, Gitleaks, Semgrep, Checkov, Trivy, Grype, OWASP ZAP, Python, Git, curl, and jq. All of these execute **inside one Docker image** built from `Dockerfile.toolbox`.
- **Vulnerable Flask app container:** intentionally old Python dependencies, hardcoded dummy token, insecure Flask setting, and root-running app. This is a separate service, not inside the security toolbox.
- **Isolated network:** `lab_net` is an internal Docker network. The vulnerable app is **not published** on Windows or WSL host ports, and has no direct Internet connection. The toolbox has separate egress for downloading vulnerability databases.
- **Persistent evidence:** Scanner JSON, stdout/stderr, Nmap results, and Wireshark PCAP files are written to the host `results/` directory. Screenshots go to `screenshots/`.
- **Later milestone:** DefectDojo requires its own multi-container Docker Compose stack; GitHub Actions is GitHub-hosted, not a daemon you install inside Kali. A CI workflow file and DefectDojo instructions are provided.

**Resources:** Plan for approximately **4–6 CPU cores, 10–12 GB Docker Desktop memory, and 20–30 GB free storage** for initial builds, image archives, Java/ZAP, and scanner databases; these are planning estimates, not measured minimums. Your 32 GB RAM system is suitable if WSL/Docker resources are allocated carefully. Running DefectDojo simultaneously needs additional resources.

## START HERE — Open the Kali graphical workstation

**Read [`GUI_SETUP_GUIDE.md`](GUI_SETUP_GUIDE.md) first.** That tutorial includes the complete graphical installation and troubleshooting steps, including the earlier `toolkbox` typo and service startup errors.

From Ubuntu WSL, inside the project folder containing `compose.yaml`:

```bash
bash scripts/set-vnc-password.sh      # mandatory, once; choose 6–8 character LOCAL lab-only VNC password
docker compose config --quiet
docker compose up -d --build
docker compose ps
curl -I http://127.0.0.1:6080/vnc.html
```

In Windows Edge or Chrome, open **http://127.0.0.1:6080/vnc.html**, click **Connect**, and enter your VNC password. Inside the graphical XFCE desktop, start **Terminal**, **Wireshark**, and **Firefox**. To open the vulnerable Flask app from inside Kali's Firefox use **http://app:5000/**, not `localhost:5000`.

### Optional: launch using Windows Remote Desktop

From the project directory in Ubuntu WSL, set a separate local RDP password once, then start the RDP-enabled configuration:

```bash
bash scripts/set-vnc-password.sh  # required if not already configured
bash scripts/set-rdp-password.sh
docker compose -f compose.yaml -f compose.xrdp.yaml up -d --build
mstsc.exe /v:127.0.0.1:3389
```

In the Remote Desktop window, accept the local self-signed certificate if prompted, select **Xorg**, and log in as `kali` with the RDP password. The certificate is regenerated when the container starts. If the connection is refused, wait for startup and retry. This opens a separate XFCE session, not the existing noVNC session; both share `/home/kali` and project files. Use the same two `-f` options on future `up` commands to keep RDP enabled. The browser desktop remains available.

RDP is bound to Windows localhost only. The RDP password is the container's `kali` account password and is stored locally in the gitignored `.secrets/rdp_password`; use a unique lab-only password. Do not expose RDP to a network.

**Safety:** The noVNC endpoint is served over HTTP and VNC legacy password authentication supports only 8 meaningful characters. It is bound to Windows localhost **for local classroom use only**, not a secure remote access design. Do not expose port 6080 through firewall rules, public networks, or reverse proxies.

## A. First-time Windows / WSL setup

1. Start **Docker Desktop** on Windows. Use **Linux containers**.
2. In Docker Desktop, enable **Settings → General → Use WSL 2 based engine** and **Settings → Resources → WSL Integration → Ubuntu** (or your actual WSL distro).
3. Open **Ubuntu/WSL terminal**, not Windows PowerShell, for the commands below.
4. Verify Docker is available (Docker Desktop must be running):

   ```bash
   docker version
   docker compose version
   docker run --rm hello-world
   ```

5. Move this extracted project into the WSL Linux filesystem, e.g. `~/projects/eegr580-container-lab/`, **not** `/mnt/c/...`, for better bind-mount performance. If ZIP is in Windows Downloads:

   ```bash
   mkdir -p ~/projects/eegr580-container-lab
   cd ~/projects/eegr580-container-lab
   # Example: adjust Windows user and filename to match your Downloads folder:
   # unzip '/mnt/c/Users/YOUR_WINDOWS_USERNAME/Downloads/EEGR580_Containerized_DevSecOps_Lab_Kit.zip'
   # cd EEGR580_Containerized_DevSecOps_Lab
   ```

   If you downloaded/extracted the project directly through VS Code or Linux, open its root folder—the one containing `compose.yaml`.

## B. The six commands that run your whole lab

From the project directory containing `compose.yaml`:

```bash
# 1. Verify the project files exist
ls compose.yaml Dockerfile.toolbox app/Dockerfile scripts/smoke-test.sh

# 2. Set up password and validate Compose syntax
bash scripts/set-vnc-password.sh
docker compose config --quiet

# 3. Build the Kali security toolbox and vulnerable application
docker compose build --pull

# 4. Start both containers in the background
docker compose up -d

# 5. Check status and open the browser desktop at http://127.0.0.1:6080/vnc.html
docker compose ps

# 6. Test every installed tool AND verify Flask is responding
docker compose exec -T toolbox bash /workspace/scripts/smoke-test.sh
```

**Expected:** `app` and `toolbox` both have status `Up`. noVNC is accessible from Windows at `http://127.0.0.1:6080/vnc.html`. The smoke test prints PASS for Kali, Nmap, TShark, Gitleaks, Semgrep, Checkov, Trivy, Grype, OWASP ZAP, Python, Git, curl, and the Flask target. The actual version evidence is saved in `results/versions.txt`.

The first Kali build is intentionally large. Building and installing packages requires an Internet connection; subsequent scans may need Internet access for vulnerability database updates.

### Enter the toolbox interactively

```bash
docker compose exec toolbox bash
# You are now INSIDE Kali. Try:
cat /etc/os-release
nmap --version | head -1
gitleaks version
semgrep --version
checkov --version
trivy --version
grype version
curl http://app:5000/health
exit
```

The commands are **already installed in the container**. Do not try to install them in Windows, Ubuntu WSL, or the Flask app container.

## C. Update 3 — Generate findings from insecure application code

```bash
# Run from the WSL HOST, inside the project root:
docker compose exec -T toolbox bash /workspace/scripts/scan-source.sh

# Review raw JSON and errors
ls -lh results/
cat results/scan-exit-codes.csv
cat results/findings-summary.txt
```

To regenerate the summary without running the scanners again, run from the project root:

```bash
docker compose exec -T toolbox python3 /workspace/scripts/summarize.py
```

The script uses `/workspace/results` inside the toolbox; do not run it directly on the WSL host.

| Scanner | Target | Evidence |
|---|---|---|
| Gitleaks | Dummy token in `app/app.py` (custom rule) | `results/gitleaks.json` |
| Semgrep | Flask SECRET_KEY assignment (local rule) | `results/semgrep.json` |
| Checkov | Insecure `app/Dockerfile` | `results/checkov.json` |
| Trivy | Flask source/dependency filesystem | `results/trivy-fs.json` |
| Grype | Flask source/dependency filesystem | `results/grype-fs.json` |

**Important:** Scanner exit code `1` may mean vulnerabilities were found; a missing/invalid JSON report or a traceback usually indicates an error. Never convert a failed scanner command into a fabricated finding. Inspect matching `.stderr.log` and JSON files. Different scanners may detect different sets of issues even when working correctly.

## D. Update 3 — Nmap + Wireshark/TShark experiment

```bash
# 1. Confirm the application is reachable INSIDE Compose
docker compose exec -T toolbox curl -fsS http://app:5000/health

# 2. Scan only your isolated 'app' service and capture HTTP traffic
docker compose exec -T toolbox bash /workspace/scripts/network-lab.sh

# 3. Inspect evidence on WSL host
cat results/nmap-app.txt
cat results/http-packets.tsv
ls -lh results/flask-traffic.pcapng
```

- **Nmap:** scans `app` TCP port 5000 with TCP connect and version detection (`-sT -sV --version-light -Pn -p 5000`).
- **Wireshark class requirement:** Kali's `tshark` **is the command-line tool from the Wireshark project**. The PCAPNG file can be opened later in Windows Wireshark GUI if desired; **the capture itself is done inside Kali**.
- **TShark privileges:** toolbox has only `NET_RAW` and `NET_ADMIN` capabilities, not `privileged: true`. No host Docker socket is mounted.
- The capture script automatically selects the network interface used to reach `app`. If capture is empty, inspect interfaces with `docker compose exec toolbox ip -br address` or `docker compose exec toolbox tshark -D`, then override using `docker compose exec -T -e CAPTURE_IFACE=eth1 toolbox bash /workspace/scripts/network-lab.sh` (select the actual interface).

## E. Compare Trivy and Grype on the **same container image**

The toolbox is **intentionally not** given access to the Docker daemon socket, because giving a security scanner the daemon socket grants extremely powerful control over the host. Instead the WSL host exports one image archive, then both tools scan that identical archive **inside Kali**.

```bash
# On WSL host:
docker compose build app
mkdir -p results
docker image save -o results/labapp-image.tar eegr580-vulnerable-flask:lab

# Both scanners run inside Kali against the exported archive:
docker compose exec -T toolbox bash /workspace/scripts/scan-image.sh

cat results/image-exit-codes.csv
cat results/findings-summary.txt
```

**Warning:** the TAR may be several hundred MB. Keep it local; do not commit it to Git or upload it as an email attachment.

## F. Optional — OWASP ZAP quick scan (inside Kali)

```bash
docker compose exec -T toolbox bash /workspace/scripts/zap-lab.sh
ls -lh results/zap-report.html
```

ZAP runs headless inside Kali, against the **internal** `http://app:5000/` URL. It can take longer than static scans and use additional memory because it starts Java. Review `results/zap.stderr.log` if it fails. This is a lab-only quick scan; do not point it at external sites.

## G. After scanning: fix result directory ownership if needed

Since the default `docker compose exec toolbox` sessions run as root to support packet capture; the XFCE GUI session runs as non-root `kali`, files may be root-owned on the WSL host. From the project root:

```bash
docker compose exec -T toolbox chown -R "$(id -u):$(id -g)" /workspace/results /workspace/screenshots
```

Run this after finishing scans, not while a capture is running.

## H. Weekly slides and lab notebook evidence

For each 5-minute update, use **5 slides**: 1. Title, 2. Progress, 3. Tools in action (real screenshots), 4. Challenges, 5. Next steps.

- **Update 2:** research, tool mapping, Kali container build design, verified installed versions if you have run the build.
- **Update 3:** actual Compose status, Nmap result, TShark packet evidence, baseline code scans.
- **Update 4:** raw findings comparison, vulnerability classification, first fixes / repeat scans.
- **Update 5:** CI/CD and DefectDojo progress, blockers.
- **Update 6:** baseline versus remediation, final evaluation, and mitigations.

The professor requires at least **three classroom tools** (Kali Linux, Nmap, Wireshark here) plus research tools. Record actual commands, versions, findings, and screenshots for each. See `templates/tool-log.md` and `templates/tool-log.csv`.

## I. Stop, rebuild, and troubleshoot

```bash
# Stop this lab's containers; preserves named cache volumes and reports
docker compose down

# Rebuild the toolbox after editing its Dockerfile
docker compose build --no-cache toolbox

# Restart
docker compose up -d

# See startup logs
docker compose logs --tail=120 toolbox app

# Check Docker disk use
docker system df
```

**Troubleshooting shortcuts**

| Symptom | What to do |
|---|---|
| `Cannot connect to Docker daemon` | Start Docker Desktop; enable WSL integration; run `docker version`. |
| `no configuration file provided` | Change into folder with `compose.yaml`; run `pwd; ls compose.yaml`. |
| toolbox build error during `apt install` | Re-run `docker compose build --pull --progress=plain toolbox` and inspect the first `E:` error; Kali rolling mirrors may temporarily lag. |
| `externally-managed-environment` | The Dockerfile creates isolated virtualenvs for Semgrep/Checkov; do **not** run system `pip install`. |
| pip wheel/dependency failure | Confirm supported Python version in Kali and Semgrep/Checkov release notes; retry a clean build or pin compatible versions. |
| `tshark: permission denied` | Confirm the toolbox has `NET_ADMIN` and `NET_RAW`; run as the default root user. |
| TShark pcap empty | Inspect `tshark -D`; choose the actual lab interface with `CAPTURE_IFACE`. |
| `Could not resolve host: app` | Check `docker compose ps` and verify both services joined `lab_net`. |
| Trivy/Grype CVE database download failed | Check toolbox egress (`curl -I https://github.com`) and proxy/DNS settings; retry after network is restored. |
| ZAP `OutOfMemoryError` | Increase Docker/WSL available memory; stop unnecessary containers; run ZAP separately. |
| Result files owned by root | Use the `docker compose exec ... chown` command above. |
| Image archive too large / low disk space | Remove old `results/labapp-image.tar` after recording evidence and keep only JSON files. |

## J. Scope limits and reproducibility

- This kit is **fully configured**, but it has **not been run in this authoring environment** because Docker daemon access is unavailable. Your `smoke-test.sh` and report scripts provide direct validation on your machine.
- Kali rolling packages, pip packages, the Grype installer, and vulnerability databases update over time. Record `results/versions.txt`, `docker image inspect` digests, and scan dates. Before the final comparative experiment, pin the base image digest, tool versions, and vulnerability DB snapshot dates.
- `results/` and `screenshots/` are excluded from Git by default to avoid committing large PCAPs, archives, or unintended sensitive data. Copy selected **sanitized** evidence to final submissions.
- The vulnerable app deliberately runs as root, while the toolbox has extra packet-capture capabilities. Neither reflects a recommended production deployment.

## K. Reference links / official installation evidence

- Kali official containers: https://www.kali.org/docs/containers/official-kalilinux-docker-images/
- Kali Gitleaks: https://www.kali.org/tools/gitleaks/
- Kali Trivy: https://www.kali.org/tools/trivy/
- Kali ZAP: https://www.kali.org/tools/zaproxy/
- Semgrep Community Edition: https://semgrep.dev/products/community-edition
- Checkov: https://www.checkov.io/2.Basics/Installing%20Checkov.html
- Grype: https://oss.anchore.com/docs/installation/grype/
- DefectDojo optional deployment: `docs/defectdojo-optional.md`

**Course guidelines:** EEGR 580-480 Final Project Guidelines, tool requirements p.1, milestones p.2, Topic 22 p.5.
