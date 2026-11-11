# Optional milestone: DefectDojo in its own Docker Compose stack

DefectDojo is **not** one standalone CLI program. The official open-source application runs a multi-container web stack (Django, nginx, database, workers, and other services). Do not try to `apt install defectdojo` inside the Kali toolbox.

Run this **later**, when your Week 3 and 4 security scans already work. All DefectDojo application components still run inside Docker containers; only Docker Desktop and Compose need to be on the WSL host.

From WSL host (outside the main project), and after verifying available RAM/disk:

```bash
cd ~/projects
git clone https://github.com/DefectDojo/django-DefectDojo.git
cd django-DefectDojo
# Optional: download DefectDojo images directly from Docker Hub
export DD_IMAGE_REGISTRY=docker.io
# FIRST inspect the upstream configuration; DO NOT START THE STACK YET.
docker compose config > /tmp/defectdojo-compose-expanded.yml
```

By default, the upstream compose file may publish port **8080** on *all* host interfaces. Before starting it, **edit the `nginx:` service `ports:` entries in `docker-compose.yml`** to add `host_ip: 127.0.0.1` to both mappings, then run `docker compose config` to verify that only loopback host bindings remain. Avoid simply adding a second mapping, which can leave the original public mapping active.

Once the bindings are restricted, start the stack:

```bash
docker compose up -d
docker compose ps
docker compose logs initializer | grep 'Admin password:'
```

Accessing the UI may require setting an admin password from its initializer logs. Never submit credentials with coursework.

When you finish, stop its stack from the DefectDojo directory:

```bash
docker compose down
```

**Why separate?** Running DefectDojo in the Kali container conflates a web server, database, and scanners, and makes startup and experiments unreliable. This split remains a **container-based lab** and gives better isolation and reproducibility.

Official documentation:
- https://github.com/DefectDojo/django-DefectDojo#quick-start-for-docker-compose
- https://github.com/DefectDojo/django-DefectDojo/blob/master/readme-docs/DOCKER.md
- https://docs.defectdojo.com/get_started/open_source/installation/

Optional Week 5 activity: upload the JSON reports using the supported DefectDojo parsers and compare deduplicated, triaged findings. Confirm each specific parser and file format is supported before importing; do not assume every JSON file has an importer.
