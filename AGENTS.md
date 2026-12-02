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
- Stacks on other hosts (Forgejo `192.168.1.107`, Nod `192.168.1.111`, n8n `192.168.1.112`) are reached over SSH;
  ask before acting on them.
- Destructive actions (`docker compose down -v`, deleting `data/`, removing images or volumes) require explicit approval.
