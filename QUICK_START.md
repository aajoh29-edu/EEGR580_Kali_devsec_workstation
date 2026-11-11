# Quick Start — Kali Linux Graphical Workstation (EEGR 580)

**From your Ubuntu WSL terminal** (not inside the container). Your host requirements are Docker Desktop with Linux-container/WSL integration and either Windows Remote Desktop or a browser. All lab security tools are installed inside the Kali Docker image.

## 1. Move into the lab folder

```bash
# Change into the extracted project directory (the folder containing compose.yaml):
cd /path/to/EEGR580_Kali_devsec_workstation
pwd
ls compose.yaml Dockerfile.toolbox
```

**Recommended:** For better bind-mount performance and Linux file permissions, copy the directory into the WSL filesystem:

```bash
mkdir -p ~/projects
cp -a /path/to/EEGR580_Kali_devsec_workstation ~/projects/
cd ~/projects/EEGR580_Kali_devsec_workstation
```

## 2. Start the GUI lab

```bash
docker version
docker compose version
bash scripts/set-vnc-password.sh  # 6-8 printable characters; NEVER reuse a real password
docker compose config --quiet
docker compose up -d --build
docker compose ps
curl -I http://127.0.0.1:6080/vnc.html
```

## 3. Open desktop in Windows

For Windows Remote Desktop instead of a browser, create a separate RDP password once, then start the optional configuration and launch the client from WSL:

```bash
bash scripts/set-rdp-password.sh
docker compose -f compose.yaml -f compose.xrdp.yaml up -d --build
mstsc.exe /v:127.0.0.1:3389
```

Accept the local self-signed certificate if prompted; it is regenerated when the container starts. If the connection is refused, wait for startup and retry. Select **Xorg** and log in as `kali` using the RDP password. RDP and VNC provide separate XFCE sessions but share the same home and project files. Use both Compose `-f` options whenever starting the RDP-enabled configuration. Port 3389 is bound to localhost; do not expose it on a network. The gitignored RDP password is also the container's `kali` account password.

Alternatively:

Open **http://127.0.0.1:6080/vnc.html** in Edge or Chrome, click **Connect**, and enter the password you set in Step 2. You should see the **Kali XFCE desktop**. Open **Applications -> Terminal Emulator** to use Nmap, Gitleaks, Semgrep, Checkov, Trivy, and Grype, or launch **Wireshark** to analyze the saved packet capture. Firefox inside Kali can open `http://app:5000/`.

`docker compose exec toolbox bash` is **terminal-only**. Remember the service is **toolbox**, not `toolkbox`.

## 4. Test tools and generate evidence (run these commands on WSL host)

```bash
docker compose exec -T toolbox bash /workspace/scripts/smoke-test.sh
docker compose exec -T toolbox bash /workspace/scripts/scan-source.sh
docker compose exec -T toolbox bash /workspace/scripts/network-lab.sh
cat results/versions.txt
cat results/nmap-app.txt
ls -lh results/flask-traffic.pcapng
```

Inside Kali GUI, open Wireshark and use **File -> Open -> `/workspace/results/flask-traffic.pcapng`**. You can also run `wireshark /workspace/results/flask-traffic.pcapng` from the Kali graphical terminal. Run live packet capture through `network-lab.sh` using the default root `docker compose exec` session; the GUI runs as non-root `kali`.

## 5. Troubleshooting

```bash
docker compose config --services      # should list toolbox and app
docker compose ps -a                 # shows stopped services too
docker compose logs --tail=100 toolbox
docker compose logs --tail=100 app
curl -v http://127.0.0.1:6080/vnc.html
```

- **`service "toolkbox" is not running`**: typo; use `toolbox`, ensure it is `Up` in `docker compose ps -a`.
- **`service "toolbox" is not running`**: check `docker compose logs toolbox`; missing `.secrets/vnc_password` means run `bash scripts/set-vnc-password.sh` first.
- **Web page loads but black desktop**: inspect `docker compose logs toolbox`; restart `docker compose restart toolbox`.
- **Port 6080 already allocated**: stop the other container with that port or change host mapping in `compose.yaml` from `127.0.0.1:6080:6080` to `127.0.0.1:6081:6080`, then use `http://127.0.0.1:6081/vnc.html`.
- **Flask unreachable from Windows**: intentional; only Kali can reach `http://app:5000/` through the isolated Docker network.

To stop your lab safely (preserves results and named volumes):

```bash
docker compose down
```

For a detailed step-by-step guide with Windows screenshots checklist, Docker validation, and troubleshooting see [`GUI_SETUP_GUIDE.md`](GUI_SETUP_GUIDE.md).
