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

## Mirror a Forgejo repo to GitHub (push mirror)
Recreates the mirror without the web UI (Repo → Settings → Mirrors).
Needs a Forgejo token from the repo owner (or an admin collaborator) with `write:repository`,
and a GitHub fine-grained token limited to the target repo, permission *Contents: Read and write*.
The GitHub repo must already exist and be empty.
```bash
FORGEJO=http://192.168.1.107:3000
REPO=tsnaketech/homelab-stack                 # owner/name on Forgejo
GH_REPO=https://github.com/tsnaketech/homelab-stack.git
GH_USER=tsnaketech
read -rsp "Forgejo token: " FJ_TOKEN; echo
read -rsp "GitHub token: "  GH_TOKEN; echo

# Create the mirror (pushes on each commit + every 8h)
curl -fsS -X POST "$FORGEJO/api/v1/repos/$REPO/push_mirrors" \
  -H "Authorization: token $FJ_TOKEN" -H "Content-Type: application/json" \
  -d "{\"remote_address\":\"$GH_REPO\",\"remote_username\":\"$GH_USER\",\"remote_password\":\"$GH_TOKEN\",\"interval\":\"8h0m0s\",\"sync_on_commit\":true}"

# Sync now, then check
curl -fsS -X POST "$FORGEJO/api/v1/repos/$REPO/push_mirrors-sync" -H "Authorization: token $FJ_TOKEN"
curl -fsS "$FORGEJO/api/v1/repos/$REPO/push_mirrors" -H "Authorization: token $FJ_TOKEN"   # see last_update / last_error
git ls-remote "$GH_REPO" main                 # must match: git rev-parse HEAD
unset FJ_TOKEN GH_TOKEN
```
List: `GET .../push_mirrors` · Delete: `DELETE .../push_mirrors/<remote_name>` (name from the list).
