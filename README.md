# homelab-stack

*[Français](README.fr.md)*

Docker Compose stacks for my homelab, deployed on the Docker host `192.168.1.100` in `/opt/homelab`.
Every web service is published by Traefik at `https://<service>.lab.local`; AdGuard resolves the names.

## Layout

| Path | Content |
|------|---------|
| `traefik/` | Reverse proxy (ports 80/443, dashboard 8888). Routes live in `config/dynamic/<service>.yaml`. Certificates come from step-ca (ACME). |
| `pki/` | Lab PKI: step-ca and the `http://pki.lab.local` page to install the root CA on your devices. `scripts/`: renewal of certificates outside Traefik. |
| `arcane/` | Web UI that manages the stacks in `services/`. |
| `homepage/` | Dashboard (`config/*.yaml`). |
| `dozzle/` | Container logs, with agents on the other hosts. |
| `services/<name>/` | One directory per application: `docker-compose.yml` + `.env.example`. |
| `PORTS.md` | Port and URL of every service, plus the next free port. |
| `COMMANDS.md` | Common commands: managing a stack, adding a service, HTTPS / PKI, GitHub mirror. |
| `VM-INIT.md` | Checklist to prepare a new Debian VM/LXC for a stack. |
| `dotfiles/` | Shell (`bashrc`, `bash_aliases`) and Vim (`vimrc.local`) config shared by the hosts; install in `VM-INIT.md` step 12. |
| `AGENTS.md` | Rules for AI agents working on this repository (`CLAUDE.md` points to it). |

Some services run on other machines (Forgejo, n8n, Nod, Splunk); `PORTS.md` lists them.

## HTTPS

Certificates are issued by the lab's own CA (step-ca), limited to `lab.local` names and `192.168.1.0/24` addresses.
Install the root CA once on each device from `http://pki.lab.local`, otherwise browsers show a warning.
Traefik renews its certificates automatically; details in `COMMANDS.md` → "HTTPS".

## Public access

A few services are reachable from the Internet through a Cloudflare Tunnel, each protected by Cloudflare Access
(no port is opened on the router). Public certificates are handled by Cloudflare, so nothing has to be installed
on the device used to connect.

## Deploy a stack

```bash
cd /opt/homelab/services/<name>
cp .env.example .env   # then fill in the secrets
docker compose up -d
```

## Not in the repository

`.env` files, keys and certificates (including the PKI in `/root/lab-pki/` and `pki/data/`), `data/`, `db/` and `logs/`
directories stay on the hosts only (see `.gitignore`). Back them up separately.

## Repositories

- Main: Forgejo, `https://forgejo.lab.local/tsnaketech/homelab-stack`
- Mirror (read only, synced by Forgejo on every push): https://github.com/tsnaketech/homelab-stack
