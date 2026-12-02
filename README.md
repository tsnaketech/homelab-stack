# homelab-stack

*[Français](README.fr.md)*

Docker Compose stacks for my homelab, deployed on the Docker host `192.168.1.100` in `/opt/homelab`.
Every web service is published by Traefik at `http://<service>.lab.local`. AdGuard resolves the names.

## Layout

| Path | Content |
|------|---------|
| `traefik/` | Reverse proxy (ports 80/443, dashboard 8888). Routes live in `config/dynamic/<service>.yaml`. Certificates come from step-ca (ACME). |
| `pki/` | Lab PKI: step-ca (ACME CA) and the `http://pki.lab.local` page to install the root CA on your devices. |
| `arcane/` | Web UI that manages the stacks in `services/`. |
| `homepage/` | Dashboard (`config/*.yaml`). |
| `dozzle/` | Container logs, with agents on the other hosts. |
| `services/<name>/` | One directory per application: `docker-compose.yml` + `.env.example`. |
| `PORTS.md` | Port and URL of every service, plus the next free port. |
| `COMMANDS.md` | Common commands: managing a stack, adding a service, GitHub mirror. |
| `VM-INIT.md` | Checklist to prepare a new Debian VM/LXC for a stack. |

Some services run on other machines (Forgejo, n8n, Nod); `PORTS.md` lists them.

## Deploy a stack

```bash
cd /opt/homelab/services/<name>
cp .env.example .env   # then fill in the secrets
docker compose up -d
```

## Not in the repository

`.env` files, keys and certificates, `data/`, `db/` and `logs/` directories stay on the host only (see `.gitignore`).
Back them up separately.

## Repositories

- Main: Forgejo, `https://forgejo.lab.local/tsnaketech/homelab-stack`
- Mirror (read only, synced by Forgejo on every push): https://github.com/tsnaketech/homelab-stack
