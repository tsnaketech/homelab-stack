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

## HTTPS (local CA)
All services are served at `https://<service>.homelab.local`; HTTP redirects to HTTPS.
The certificate `*.homelab.local` (+ `*.splunk.homelab.local`) is signed by a homelab root CA:

| File | Content |
|------|---------|
| `traefik/homelab-ca.crt` | Public root certificate, to install on every device (valid until 2036) |
| `/root/homelab-ca/` | CA private key and OpenSSL configs. **Not in git, back it up.** |
| `traefik/certs/homelab.{crt,key}` | Certificate served by Traefik (`config/dynamic/tls.yaml`), valid 825 days |

The CA is name-constrained: it can only sign `homelab.local` names and `192.168.1.0/24` addresses.

### Trust the CA on a device
- **Windows**: double-click `homelab-ca.crt` → Install → Local Machine → *Trusted Root Certification Authorities*.
- **macOS**: `sudo security add-trusted-cert -d -r trustRoot -k /Library/Keychains/System.keychain homelab-ca.crt`
- **Debian/Ubuntu**: `sudo cp homelab-ca.crt /usr/local/share/ca-certificates/ && sudo update-ca-certificates`
- **Android**: Settings → Security → Encryption & credentials → Install a certificate → CA certificate.
- **iOS**: open the file, install the profile, then Settings → General → About → Certificate Trust Settings → enable it.
- **Firefox** uses its own store: Settings → Certificates → View Certificates → Authorities → Import.

Check the fingerprint after download: `openssl x509 -in homelab-ca.crt -noout -fingerprint -sha256`
→ `0E:ED:26:FE:C8:07:54:A2:6B:DD:D3:7B:EB:28:CA:11:C6:15:4C:D4:0D:C5:D2:3D:F0:10:29:0E:CA:64:F2:51`

### Renew the certificate (before March 2029)
Add a name: edit `subjectAltName` in `/root/homelab-ca/leaf.cnf` first.
```bash
cd /root/homelab-ca
openssl req -new -key /opt/homelab/traefik/certs/homelab.key -config leaf.cnf -out leaf.csr
openssl x509 -req -in leaf.csr -CA homelab-ca.crt -CAkey ca.key -CAserial homelab-ca.srl \
  -days 825 -sha256 -extfile leaf.cnf -extensions v3 -out leaf.crt
cat leaf.crt homelab-ca.crt > /opt/homelab/traefik/certs/homelab.crt
openssl x509 -in leaf.crt -noout -enddate      # Traefik reloads the file by itself
```
