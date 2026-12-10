# homelab-stack

*[English](README.md)*

Stacks Docker Compose de mon homelab, déployées sur l'hôte Docker `192.168.1.100` dans `/opt/homelab`.
Traefik publie chaque service web à l'adresse `https://<service>.lab.local`, et AdGuard résout ces noms.

## Organisation

| Chemin | Contenu |
|--------|---------|
| `traefik/` | Reverse proxy (ports 80/443, tableau de bord sur 8888). Les routes sont dans `config/dynamic/<service>.yaml`. Les certificats viennent de step-ca (ACME). |
| `pki/` | PKI du lab : step-ca et la page `http://pki.lab.local` pour installer la CA racine sur tes appareils. `scripts/` : renouvellement des certificats hors Traefik. |
| `arcane/` | Interface web qui gère les stacks de `services/`. |
| `homepage/` | Page d'accueil du homelab (`config/*.yaml`). |
| `dozzle/` | Logs des conteneurs, avec des agents sur les autres machines. |
| `services/<nom>/` | Un dossier par application : `docker-compose.yml` + `.env.example`. |
| `PORTS.md` | Port et adresse de chaque service, et prochain port libre. |
| `COMMANDS.md` | Commandes courantes : gérer une stack, ajouter un service, HTTPS / PKI, miroir GitHub. |
| `VM-INIT.md` | Procédure pour préparer une nouvelle VM/LXC Debian qui accueillera une stack. |
| `dotfiles/` | Config du shell (`bashrc`, `bash_aliases`) et de Vim (`vimrc.local`) commune aux hôtes ; installation à l’étape 12 de `VM-INIT.md`. |
| `AGENTS.md` | Règles pour les agents IA qui travaillent sur ce dépôt (`CLAUDE.md` y renvoie). |

Certains services tournent sur d'autres machines (Forgejo, n8n, Nod, Splunk) ; ils sont listés dans `PORTS.md`.

## HTTPS

Les certificats sont émis par la CA du lab (step-ca), limitée aux noms en `lab.local` et aux adresses `192.168.1.0/24`.
Installe la CA racine une fois sur chaque appareil depuis `http://pki.lab.local`, sinon le navigateur affiche un avertissement.
Traefik renouvelle ses certificats tout seul ; détails dans `COMMANDS.md`, section « HTTPS ».

## Accès public

Quelques services sont accessibles depuis Internet via un tunnel Cloudflare, chacun protégé par Cloudflare Access
(aucun port n'est ouvert sur la box). Les certificats publics sont gérés par Cloudflare : rien à installer
sur l'appareil qui se connecte.

## Déployer une stack

```bash
cd /opt/homelab/services/<nom>
cp .env.example .env   # puis renseigner les secrets
docker compose up -d
```

## Ce qui n'est pas dans le dépôt

Les fichiers `.env`, les clés et certificats (dont la PKI dans `/root/lab-pki/` et `pki/data/`), et les dossiers `data/`, `db/`
et `logs/` restent uniquement sur les machines (voir `.gitignore`). Il faut les sauvegarder à part.

## Dépôts

- Principal : Forgejo, `https://forgejo.lab.local/tsnaketech/homelab-stack`
- Miroir (lecture seule, synchronisé par Forgejo à chaque push) : https://github.com/tsnaketech/homelab-stack
