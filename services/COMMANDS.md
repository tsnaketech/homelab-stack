# Useful commands

## Generate a secret
```bash
openssl rand -base64 32   # or: openssl rand -hex 32
```

## Manage a stack (from its directory)
```bash
docker compose up -d                          # start / apply changes
docker compose pull && docker compose up -d   # update
docker compose logs -f                        # follow logs
docker compose down                           # stop (data is kept)
```

## Add a service
1. Create `/opt/homelab/services/<name>/docker-compose.yml` following the common template:
   `image`, `container_name`, `hostname`, `restart: unless-stopped`, `ports` (quoted),
   `environment` (with `TZ: ${TZ:-Europe/Paris}`), `volumes` (relative `./data`), secrets in `.env`,
   documented in `.env.example` (`cp .env.example .env`).
2. Take the next free port listed in `PORTS.md` and record it there.
3. Create the route `/opt/homelab/traefik/config/dynamic/<name>.yaml` (copy an existing file).

Stacks are managed graphically with Arcane (`/opt/homelab/arcane`), which reads `/opt/homelab/services`.
