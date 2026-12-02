# homelab-stack

*[English](README.md)*

Stacks Docker Compose de mon homelab, déployées sur l'hôte Docker `192.168.1.100` dans `/opt/homelab`.
Traefik publie chaque service web à l'adresse `http://<service>.lab.local`, et AdGuard résout ces noms.

## Organisation

| Chemin | Contenu |
|--------|---------|
| `traefik/` | Reverse proxy (ports 80/443, tableau de bord sur 8888). Les routes sont dans `config/dynamic/<service>.yaml`. Les certificats viennent de step-ca (ACME). |
| `pki/` | PKI du lab : step-ca (CA ACME) et la page `http://pki.lab.local` pour installer la CA racine sur tes appareils. |
| `arcane/` | Interface web qui gère les stacks de `services/`. |
| `homepage/` | Page d'accueil du homelab (`config/*.yaml`). |
| `dozzle/` | Logs des conteneurs, avec des agents sur les autres machines. |
| `services/<nom>/` | Un dossier par application : `docker-compose.yml` + `.env.example`. |
| `PORTS.md` | Port et adresse de chaque service, et prochain port libre. |
| `COMMANDS.md` | Commandes courantes : gérer une stack, ajouter un service, miroir GitHub. |
| `VM-INIT.md` | Procédure pour préparer une nouvelle VM/LXC Debian qui accueillera une stack. |

Certains services tournent sur d'autres machines (Forgejo, n8n, Nod) ; ils sont listés dans `PORTS.md`.

## Déployer une stack

```bash
cd /opt/homelab/services/<nom>
cp .env.example .env   # puis renseigner les secrets
docker compose up -d
```

## Ce qui n'est pas dans le dépôt

Les fichiers `.env`, les clés et certificats, et les dossiers `data/`, `db/` et `logs/` restent uniquement sur l'hôte (voir `.gitignore`).
Il faut les sauvegarder à part.

## Dépôts

- Principal : Forgejo, `https://forgejo.lab.local/tsnaketech/homelab-stack`
- Miroir (lecture seule, synchronisé par Forgejo à chaque push) : https://github.com/tsnaketech/homelab-stack
