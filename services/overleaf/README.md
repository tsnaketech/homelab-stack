# Overleaf Community Edition: Docker deployment

This directory contains a `docker-compose.yml` and a `Dockerfile` to deploy an Overleaf Community Edition instance with MongoDB and Redis. The `Dockerfile` bakes the extra LaTeX packages into the image so they survive container re-creation.

## Contents

- [Overleaf Community Edition: Docker deployment](#overleaf-community-edition-docker-deployment)
  - [Contents](#contents)
  - [1. Prerequisites](#1-prerequisites)
  - [2. Files](#2-files)
  - [3. Installation](#3-installation)
  - [4. Creating the first admin account](#4-creating-the-first-admin-account)
  - [5. Access](#5-access)
  - [6. Persistent data](#6-persistent-data)
  - [7. Useful commands](#7-useful-commands)
  - [8. LaTeX packages (custom image)](#8-latex-packages-custom-image)
  - [9. Troubleshooting](#9-troubleshooting)
  - [10. Notes](#10-notes)

---

## 1. Prerequisites

- Docker and Docker Compose installed
- Port `8091` free on the host (mapped to container port 80)

## 2. Files

| File | Purpose |
|---|---|
| `docker-compose.yml` | `overleaf`, `mongo`, `redis` services |
| `Dockerfile` | `sharelatex-custom` image: official image + LaTeX packages |
| `mongodb-init-replica-set.js` | MongoDB replica set initialization |
| `.env.example` | template for `.env` (secrets) |
| `data/` | host directory mounted into the container (created automatically) |

Container names: `overleaf`, `overleaf-mongo`, `overleaf-redis`.

## 3. Installation

1. Adjust the settings:
   - `OVERLEAF_SITE_URL` (in `docker-compose.yml`): actual access URL (here `https://overleaf.homelab.local`, through Traefik)
   - `OVERLEAF_INVITE_TOKEN_SECRET` (in `.env`, see `cp .env.example .env`): replace with a strong value:
     ```bash
     openssl rand -hex 32
     ```

2. Check that `mongodb-init-replica-set.js` sits next to `docker-compose.yml` (as a file, not a directory). Expected content:
   ```js
   rs.initiate({_id: "overleaf", members: [{_id: 0, host: "mongo:27017"}]});
   ```
   It is mounted into `/docker-entrypoint-initdb.d/` and only runs on first start, when the `overleaf_mongo` volume is empty.

3. Build the image and start the containers:
   ```bash
   docker compose build
   docker compose up -d
   ```

4. Check the replica set. If Overleaf hangs on `500_check_db_access.sh`, it is almost always because the replica set is not initialized:
   ```bash
   docker exec -it overleaf-mongo mongosh --eval "rs.status()"
   ```
   If the answer is `no replset config has been received`, initialize it manually:
   ```bash
   docker exec -it overleaf-mongo mongosh --eval \
   'rs.initiate({_id:"overleaf",members:[{_id:0,host:"mongo:27017"}]})'
   docker compose restart overleaf
   ```
   Check that the node is `PRIMARY`:
   ```bash
   docker exec -it overleaf-mongo mongosh --eval "rs.status().members[0].stateStr"
   ```

## 4. Creating the first admin account

There are no default credentials: the admin account is created by hand. `EMAIL_CONFIRMATION_DISABLED` is enabled, so accounts are usable without email confirmation.

```bash
docker exec -it overleaf /bin/bash -c \
"cd /overleaf/services/web && node modules/server-ce-scripts/scripts/create-user.mjs --email=admin@example.com --admin"
```

If the `.mjs` script cannot be found, try the `.js` version (`create-user.js`).

The command prints an activation link to open in the browser to set the password. Its host comes from `OVERLEAF_SITE_URL`: if it is wrong, replace the host in the link by hand with the actual address.

## 5. Access

- Web interface: `https://overleaf.homelab.local/` (or directly `http://192.168.1.100:8091/`)
- Administration: `https://overleaf.homelab.local/admin`
- User creation: `https://overleaf.homelab.local/admin/register`

## 6. Persistent data

| Item | Type | Content |
|---|---|---|
| `./data` | host directory, mounted on `/var/lib/overleaf` | projects, uploads, cache |
| `overleaf_mongo` | named Docker volume | MongoDB database |
| `overleaf_redis` | named Docker volume | Redis cache |

Backing up `./data` and both named volumes backs up the whole instance.

```bash
docker volume ls | grep overleaf          # list volumes
docker volume inspect overleaf_mongo      # locate a volume on the host disk
```

LaTeX packages are not in these volumes: they live in the `sharelatex-custom` image (see section 8).

Warning: renaming a volume or changing the database name in `OVERLEAF_MONGO_URL` (e.g. `sharelatex` → `overleaf`) creates an empty database. Accounts and projects from the old database are then no longer visible, even if `./data` is kept.

## 7. Useful commands

```bash
# Logs
docker logs -f overleaf
docker compose logs mongo --tail 50

# Mongo replica set status
docker exec -it overleaf-mongo mongosh --eval "rs.status()"

# Restart
docker compose restart overleaf

# Clean shutdown (stop_grace_period: 60s lets running compilations finish)
docker compose down

# Update: pull the base image again and rebuild
docker compose build --pull
docker compose up -d
```

Since the LaTeX packages are in the image, `down` then `up` and updates no longer remove them.

## 8. LaTeX packages (custom image)

The Overleaf image ships a minimal TeX Live. Extra packages are installed at build time by the `Dockerfile`:

```dockerfile
FROM sharelatex/sharelatex:latest

RUN tlmgr update --self && \
    tlmgr install \
      xcolor titlesec enumitem hyperref marvosym needspace wasysym etoolbox \
      adjustbox tikz-cd eso-pic textpos tex-gyre psnfss helvetic avantgar \
      courier times ec cm-super pgf collectbox wasy wasy-type1 && \
    mktexlsr && \
    updmap-sys && \
    fmtutil-sys --all
```

In `docker-compose.yml`, the `overleaf` service uses:

```yaml
    build: .
    image: sharelatex-custom:latest
```

To add a package: add it to the `tlmgr install` list, then:

```bash
docker compose build
docker compose up -d
```

Then, in Overleaf, use **Recompile from scratch**.

Notes:

- `tikz` is not a TeX Live package: TikZ is provided by `pgf`. Putting `tikz` in `tlmgr install` causes `package tikz not present in repository` and makes the build fail.
- If `tlmgr update --self` fails (the image's TeX Live is older than the remote repository), remove that command or pin a historic repository matching the TeX Live version.
- Heavy alternative: install the full TeX Live (several GB) by replacing the `tlmgr install` command with `tlmgr install scheme-full`.
- One-off install without rebuilding (lost when the container is re-created):
  ```bash
  docker exec -it overleaf tlmgr install package-name
  docker exec -it overleaf mktexlsr
  ```

## 9. Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| Logs stuck on `500_check_db_access.sh` | replica set not initialized | see section 3, step 4 |
| `No such container: sharelatex_mongo` or `overleaf_mongo` | old container names | use `overleaf-mongo` and `overleaf` |
| `package tikz not present in repository` at build | `tikz` is not a package | use `pgf` |
| Accounts / projects gone after a config change | new volume or new Mongo database | go back to the old volume and database name |
| Activation link with the wrong host | wrong `OVERLEAF_SITE_URL` | fix the variable, then `docker compose up -d` |
| `File 'xxx.sty' not found` | package missing from the minimal TeX Live | add it to the `Dockerfile` and rebuild |
| `Enter file name:` / `Emergency stop` on `\usepackage{...}` | non-existent package (e.g. `\usepackage{avant}`) | remove the line; for Avant Garde: `\fontfamily{pag}\selectfont` or `\usepackage{tgadventor}` |
| `Font T1/phv/... not loadable: Metric (TFM) file not found` | missing Helvetica fonts | `psnfss helvetic` in the `Dockerfile` |
| `Font TS1/phv/... not loadable` | same (TS1 encoding) | same, plus `ec cm-super` |
| `Font U/wasy/... not loadable` | missing `wasy` fonts | `wasy wasy-type1` in the `Dockerfile` |
| Cascading errors | the last error is not the first one | read the log from the first line starting with `!` |

Alternative to Helvetica if the fonts cause trouble: `\usepackage{tgheros}` (provided by `tex-gyre`).

## 10. Notes

- The Docker Hub image name is still `sharelatex/sharelatex`, even though the project is called Overleaf Community Edition.
- Internal paths use `/overleaf` (no longer `/var/www/sharelatex`).
- `ENABLE_CONVERSIONS="true"` enables conversion of images and linked files. An external conversion service must be configured to use it fully.
- `EMAIL_CONFIRMATION_DISABLED="true"`: keep it only on a trusted network (LAN/VPN), since any account created is usable immediately without email verification.
- Do not publish `OVERLEAF_INVITE_TOKEN_SECRET`: generate a new one with `openssl rand -hex 32` for every new installation.
