# Instructions for AI agents

Read `README.md` first for the layout. This repo is the live configuration of `/opt/homelab` on the Docker host `192.168.1.100`.

## Rules

- **Never commit secrets.** Secrets go in `.env` (git-ignored); document every variable in `.env.example` with an empty or placeholder value.
  Never commit `data/`, `db/`, `logs/`, keys, certificates or databases. The GitHub mirror is **public**.
- Check `git status` before committing: no `.env`, `*.pem`, `*.db` or runtime data must appear.
- Forgejo is the main remote (`origin`); never push to GitHub directly, Forgejo mirrors it.
- Write files and commit messages in English.

## Conventions for a service

Follow "Add a service" in `COMMANDS.md`:

- `services/<name>/docker-compose.yml` with `image` (pinned version when possible), `container_name`, `hostname`,
  `restart: unless-stopped`, quoted `ports`, `TZ: ${TZ:-Europe/Paris}`, relative volumes (`./data`), `env_file: .env`.
- Take the next free port from `PORTS.md` and update the table and the "Next free port" line.
- Add the Traefik route `traefik/config/dynamic/<name>.yaml` (copy an existing one: entrypoint `websecure`,
  middleware `security-headers`, backend `http://192.168.1.100:<port>`). Traefik reloads this directory by itself.
  HTTPS is automatic: Traefik gets a certificate for `<name>.lab.local` from step-ca (see "HTTPS" in `COMMANDS.md`).
  Never add a default certificate in `traefik/config/dynamic/` (it would stop ACME issuance).
- Apps that need their public URL (e.g. `NEXTAUTH_URL`, `*_APP_URL`, `*_SITE_URL`) use `https://<name>.lab.local`.
- Add the service to `homepage/config/services.yaml` if it should appear on the dashboard.

## Making changes

- Validate a compose file with `docker compose config -q` before `docker compose up -d`.
- After a change, check the container (`docker compose ps`, `docker compose logs --tail 50`) and its URL.
- Other hosts are reached over SSH with one key per host (`/root/.ssh/id_ed25519_<app>`); ask before acting on them:

  | Host | IP | SSH account | Notes |
  |------|----|-------------|-------|
  | Forgejo | `192.168.1.107` | `root` | `/opt/forgejo`; `ROOT_URL` comes from `.env` (it overwrites `app.ini`). CI runner: `/opt/forgejo-runner` (Forgejo Runner 13, label `docker`, 1 job at a time) |
  | Nod | `192.168.1.111` | `root` | `/opt/nod/deployment/self-host` |
  | n8n | `192.168.1.112` | `n8n` | `/opt/n8n`; public URL `n8n.<public-domain>` |
  | Splunk | `192.168.1.71` | `splunk` (no sudo) | native `/opt/splunk`; restart with `/opt/splunk/bin/splunk restart` |
  | Syncthing | `192.168.1.102` | `root` | `/opt/syncthing` (config and synced Obsidian notes) |

  All of them are Proxmox LXCs: their DNS (`/etc/resolv.conf`) is set on the Proxmox host (`pct set`), not inside.
- Destructive actions (`docker compose down -v`, deleting `data/`, removing images or volumes) require explicit approval.

## TLS and DNS

- Internal names are `*.lab.local`, resolved by AdGuard `192.168.1.32` (rewrite `*.lab.local` -> `192.168.1.100`).
  `services/adguard` (route to `192.168.1.100:8083`) is a future replacement, not started yet: do not repoint the
  route to `.32`. Other services under `services/` may also be stopped on purpose (route answers 503).
- The lab root CA is name-constrained to `lab.local` and `192.168.1.0/24`: it cannot sign public names.
  Its key is offline in `/root/lab-pki/`; never copy it, never commit it.
- A host outside Traefik that talks to a lab service must trust `pki/web/lab-root-ca.crt`; do not use
  `insecureSkipVerify` / `noTLSVerify` against lab certificates.
- Certificates issued outside Traefik need a renewal job (example: `pki/scripts/renew-splunk.sh`, cron
  `/etc/cron.d/lab-pki-renew-splunk`). Generate the key on the target host, send only the CSR to step-ca.

## Public exposure (Cloudflare)

- The public domain is not written in this repository (public mirror): use `<public-domain>` in docs.

- Public access goes only through the Cloudflare Tunnel (`cloudflared`) on the public domain (`<service>.<public-domain>`); never open ports on the router.
- Every public hostname must be behind a Cloudflare Access application (Allow policy on the owner's e-mail).
  Exceptions are explicit Bypass applications on precise paths only, e.g. n8n `/webhook`, `/webhook-test`,
  `/webhook-waiting`, `/form`, `/mcp`.
- Do not use a wildcard hostname (`*.<public-domain>`) in an Access application: it changes the policy of every service.
- Publish only web UIs (e.g. Splunk 8000), never management APIs or ingestion ports (Splunk 8089, 8088, 9999).
- After a change, test from outside: protected URLs must redirect (302) to the Cloudflare Access login page (`<team>.cloudflareaccess.com`).
