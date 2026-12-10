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

## HTTPS (lab PKI, step-ca)
All services are served at `https://<service>.lab.local`; HTTP redirects to HTTPS, except `http://pki.lab.local`.

| Piece | Where |
|-------|-------|
| Root CA "Lab Root CA" (until 2036, name-constrained to `lab.local` + `192.168.1.0/24`) | Cert: `pki/web/lab-root-ca.crt`. **Key offline in `/root/lab-pki/` (not in git, back it up)** |
| Intermediate CA + step-ca | `pki/` stack, `https://192.168.1.100:8097` (data in `pki/data/`, not in git) |
| Distribution page | `http://pki.lab.local` (`pki/web/`): `.crt`, Apple profile, Linux script, fingerprint |
| Service certificates | Traefik ACME resolver `stepca`: one 90-day certificate per router, renewed automatically (`traefik/acme/acme.json`) |
| Emergency wildcard `*.lab.local` (until Dec 2028) | `traefik/certs/lab.{crt,key}`, enabled only via `traefik/config/fallback/tls-fallback.yaml` |

Provisioners: `acme` (ACME, 90 days) and `admin` (JWK, up to 2 years; password in `/root/lab-pki/provisioner.pass`).
Root fingerprint: `FE:DF:46:9B:3A:9C:A0:CA:1F:21:5E:9D:C2:3F:BC:38:06:DB:2E:DF:6A:D3:9D:DC:D0:CC:96:E3:6A:0E:2F:1F`

### Trust the CA on a device
Open `http://pki.lab.local` on the device and follow the instructions for its OS.
Linux hosts: `curl -fsS http://pki.lab.local/install.sh | sudo sh` (checks the fingerprint).

#### Windows (and Git for Windows)
Install the root CA in the Windows store (PowerShell):
```powershell
Invoke-WebRequest http://pki.lab.local/lab-root-ca.crt -OutFile $env:TEMP\lab-root-ca.crt
(Get-PfxCertificate $env:TEMP\lab-root-ca.crt).GetCertHashString('SHA256')
# must print FEDF469B3A9CA0CA1F215E9DC23FBC3806DB2EDF6AD39DDCD0CC96E36A0E2F1F, otherwise stop
Import-Certificate -FilePath $env:TEMP\lab-root-ca.crt -CertStoreLocation Cert:\CurrentUser\Root
# all users of the PC: Cert:\LocalMachine\Root from an administrator PowerShell
```
Git for Windows uses its own OpenSSL bundle and ignores the Windows store
(`SSL certificate problem: unable to get local issuer certificate`). Make it use the Windows store:
```powershell
git config --global http.sslBackend schannel
```
Alternative that keeps OpenSSL, scoped to one host: `git config --global http.https://forgejo.lab.local/.sslCAInfo "$env:USERPROFILE\lab-root-ca.crt"`.
Never use `http.sslVerify false`.

### A new service
Nothing to do: a router on `websecure` with `Host(`<name>.lab.local`)` gets its certificate from step-ca on first load.
Requirements: AdGuard (`192.168.1.32`) resolves the name to `192.168.1.100` (rewrite `*.lab.local`), and the name is under `lab.local`.

### Check / troubleshoot
```bash
docker compose -f /opt/homelab/pki/docker-compose.yml ps                      # step-ca must be healthy
grep -iE 'acme|lego' /opt/homelab/traefik/logs/traefik.log | tail               # issuance / renewal
echo | openssl s_client -connect 127.0.0.1:443 -servername <name>.lab.local 2>/dev/null | openssl x509 -noout -issuer -enddate
```
Do not put a default certificate in `traefik/config/dynamic/`: Traefik would consider every name covered and stop asking step-ca.

### Certificate for something outside Traefik (Proxmox, Splunk, …)
- ACME client: directory `https://192.168.1.100:8097/acme/acme/directory`, trust `lab-root-ca.crt`.
- Or manually (up to 2 years):
```bash
docker exec -it step-ca step ca certificate host.lab.local host.crt host.key --provisioner admin --not-after 8760h
docker cp step-ca:/home/step/host.crt . && docker cp step-ca:/home/step/host.key . && docker exec step-ca rm /home/step/host.crt /home/step/host.key
```

### Splunk (192.168.1.71)
Splunk Web (8000) and splunkd (8089) use a lab certificate (`splunk.lab.local`, `api.splunk.lab.local`, IP `192.168.1.71`), valid 1 year.
- Files on Splunk: `/opt/splunk/etc/auth/lab/` (key generated there, never copied). Config: `[sslConfig]` in `server.conf`
  (`serverCert`, `sslRootCAPath` = Splunk default CAs + lab root), `privKeyPath`/`serverCert` in `web.conf`.
  Backup of the previous config: `/opt/splunk/etc/system/local/backup-lab-2026-12-02/`.
- Traefik verifies Splunk with the lab root (`splunk-transport` in `traefik/config/dynamic/splunk.yaml`).
- Renewal: `pki/scripts/renew-splunk.sh` (renews when < 30 days left, `--force` to renew now; restarts Splunk).
  SSH access: `/root/.ssh/id_ed25519_splunk`, account `splunk`. Schedule it, e.g. `/etc/cron.d/lab-pki-renew-splunk`:
  `17 4 * * * root /opt/homelab/pki/scripts/renew-splunk.sh >> /var/log/lab-pki-renew-splunk.log 2>&1`

### Renew the emergency wildcard (before December 2028)
```bash
docker exec -i step-ca sh -c 'umask 077; cat > /tmp/pp; cd /tmp && step ca certificate "*.lab.local" lab.crt lab.key \
  --san "*.lab.local" --san lab.local --san "*.splunk.lab.local" --provisioner admin \
  --provisioner-password-file /tmp/pp --not-after 17520h --kty RSA --size 2048 -f; rm -f /tmp/pp' < /root/lab-pki/provisioner.pass
docker cp step-ca:/tmp/lab.crt /opt/homelab/traefik/certs/lab.crt && docker cp step-ca:/tmp/lab.key /opt/homelab/traefik/certs/lab.key
docker exec step-ca rm -f /tmp/lab.crt /tmp/lab.key; chmod 600 /opt/homelab/traefik/certs/lab.key
```

### Intermediate CA (expires 10 years after creation, Dec 2036)
Re-signing it needs the offline root key (`/root/lab-pki/root_ca.key`, password `root.pass`): see `step ca init --root --key` / `step certificate create --profile intermediate-ca`.

## CI: Forgejo Actions runner (Forgejo LXC 192.168.1.107)
`/opt/forgejo-runner` on the Forgejo LXC (not in this repo): `docker-compose.yml`, `data/config.yml`, `data/.runner`
(registration secret, never copy), `certs/lab-root-ca.crt` (mounted read-only into jobs).

- Runner `forgejo-lxc`, image `data.forgejo.org/forgejo/runner:13`, global (all repos), 1 job at a time (1 GB RAM).
- Labels `docker`, `ubuntu-latest`, `debian-latest` -> `data.forgejo.org/oci/node:22-bookworm`.
- The runner talks to `http://forgejo:3000` (network `forgejo_default`); jobs use `https://forgejo.lab.local` and trust the
  lab CA through `NODE_EXTRA_CA_CERTS` and a git `sslCAInfo` scoped to forgejo.lab.local. Jobs need the LXC DNS on AdGuard.
- Jobs run as sibling containers through the host Docker socket: only for my own repos, never for third-party code.
- The runner ignores `options` set in a workflow `container:` block: job container options live only in
  `container.options` of `data/config.yml`:
  - `--dns-search .`: the LXC has `search lab.local` and AdGuard rewrites `*.lab.local` to Traefik. Resolvers that try
    the search domain first (pnpm 12) would get `registry.npmjs.org.lab.local` -> Traefik -> lab certificate
    (`invalid peer certificate: UnknownIssuer`).
  - `--security-opt seccomp=unconfined`: lets Buildah create user namespaces to build images without the Docker socket
    (vfs storage, chroot isolation; no `/dev/fuse` in the LXC). Applies to every job.

Workflow file: `.forgejo/workflows/<name>.yml` with `runs-on: docker`.
Sandbox repo to try workflows: `tsnaketech/test` (push credentials for the `claude` account: `/root/.git-credentials-forgejo-test`).
```bash
cd /opt/forgejo-runner && docker compose logs --tail 50      # on 192.168.1.107
# re-register (e.g. after deleting the runner in Site administration -> Actions -> Runners):
TOKEN=$(docker exec -u git forgejo forgejo forgejo-cli actions generate-runner-token)
docker run --rm -u 1000:1000 --network forgejo_default -v /opt/forgejo-runner/data:/data -e TOKEN data.forgejo.org/forgejo/runner:13 \
  sh -c 'forgejo-runner register --no-interactive --config /data/config.yml --instance http://forgejo:3000 --token "$TOKEN" --name forgejo-lxc'
unset TOKEN; docker compose restart
```
