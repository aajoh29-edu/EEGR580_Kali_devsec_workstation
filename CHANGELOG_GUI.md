# GUI upgrade notes

This edition is an evolution of the earlier command-line EEGR 580 Kali toolbox lab. It adds:

- Kali XFCE desktop, Firefox ESR, graphical Wireshark.
- TigerVNC and noVNC, with browser access published on **127.0.0.1:6080 only**.
- Per-installation VNC password stored in a local `.secrets/` file, not in Compose YAML.
- A persistent `kali_home` volume for desktop settings and preferences.
- New setup guide, desktop troubleshooting, and GUI shortcuts.
- Retains two-container design, source scans, image archive scans, Nmap/TShark exercises and experiment logs.

**No Docker runtime test was possible in the authoring environment.** Build and verify with provided smoke-test and Compose commands on your workstation.
