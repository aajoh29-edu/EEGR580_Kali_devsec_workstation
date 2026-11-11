# Project Audit and Validation

## 1. Project Architecture

The project is a two-service Docker Compose lab:

- `toolbox` builds a Kali rolling image with XFCE, TigerVNC/noVNC, Wireshark/TShark, Nmap, and security scanners.
- `app` builds an intentionally vulnerable Flask training target.
- `lab_net` is an internal network between the services. The Flask port is not published to the host.
- `update_net` gives the toolbox controlled outbound access for package and vulnerability database updates.
- `results/` and `screenshots/` are bind-mounted evidence directories; scanner caches use named volumes.

The toolbox starts `/usr/local/bin/start-desktop.sh` directly. That launcher creates VNC authentication, starts the XFCE session, waits for VNC readiness, and runs noVNC/websockify.

## 2. Problems Identified

1. `gui/start-desktop.sh` contained a systemd unit instead of the required shell launcher. The container copied this file as its entrypoint, so the GUI could not start.
2. The active toolbox Dockerfile installed and configured systemd even though the documented architecture uses a direct VNC entrypoint. This added unnecessary startup complexity and conflicted with the Compose security model.
3. The quick-start guides used a stale hardcoded project path that did not match this repository directory.

Validation commands could not be executed in this environment. The shell sandbox rejected access because local network access is disabled, so Docker, Git, and runtime checks were not available.

## 3. Corrections Implemented

- Restored the VNC/noVNC launcher in `gui/start-desktop.sh`, including secret validation, password-file creation, desktop launchers, VNC readiness checking, and foreground websockify execution.
- Removed systemd installation, masking, service enablement, and the unused systemd init command from `Dockerfile.toolbox`.
- Removed the obsolete cgroup bind mount and `privileged: true` from `compose.yaml`; the existing `NET_RAW` and `NET_ADMIN` capabilities remain for the documented capture workflow.
- Corrected `gui/vnc-desktop.service` to reference the installed launcher if an external systemd wrapper is used.
- Replaced stale hardcoded paths in `QUICK_START.md` and `GUI_SETUP_GUIDE.md` with portable project-directory guidance.

## 4. Build Results

Not executed. Docker commands were blocked by the sandbox environment before a build could start.

## 5. Test Results

Not executed. The repository provides:

```bash
docker compose config --quiet
docker compose build --pull
docker compose up -d
docker compose exec -T toolbox bash /workspace/scripts/smoke-test.sh
```

These commands must be run from Ubuntu WSL with Docker Desktop running.

## 6. Docker and Service Status

Not verified in this environment. Expected services are `toolbox` and `app`; the expected browser endpoint is `http://127.0.0.1:6080/vnc.html`.

## 7. Security Findings

The `app` service is intentionally vulnerable for classroom scanning exercises. Its hardcoded marker and Flask key are documented training fixtures, and the app is isolated from host-published ports. No scanner was run during this audit, so no new scanner findings are claimed.

The toolbox no longer requires `privileged: true` or a Docker socket. It retains only the network capabilities required by the packet-capture exercise.

## 8. Outstanding Issues

- Docker build, startup, smoke tests, scanner runs, network capture, and three-run repeatability remain to be verified on a host with Docker Desktop and WSL integration.
- Kali rolling package availability and vulnerability database updates depend on external network access.

## 9. Reproduction Instructions

From Ubuntu WSL, in the project root:

```bash
bash scripts/set-vnc-password.sh
docker compose config --quiet
docker compose up -d --build
docker compose ps -a
curl -I http://127.0.0.1:6080/vnc.html
docker compose exec -T toolbox bash /workspace/scripts/smoke-test.sh
```

Open `http://127.0.0.1:6080/vnc.html` in a Windows browser. Use `http://app:5000/` only from inside the toolbox network.

## 10. Final Assessment

**Partially operational based on static inspection.** The confirmed entrypoint and container-model defects were corrected, but runtime operation cannot be declared until the Compose build, startup, health, and smoke-test sequence is executed on a Docker-enabled WSL host.
