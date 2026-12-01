# Service ports and URLs

Host: `192.168.1.100` — Traefik reverse proxy: `https://<service>.homelab.local` (local CA, see `COMMANDS.md`)

| Service         | Host port | Container port | Traefik URL                          | Directory                  |
|-----------------|-----------|----------------|--------------------------------------|----------------------------|
| traefik (dash)  | 8888      | 8080           | https://traefik.homelab.local         | /opt/homelab/traefik               |
| arcane          | 3552      | 3552           | https://arcane.homelab.local          | /opt/homelab/arcane                |
| homepage        | 8095      | 3000           | https://homepage.homelab.local        | /opt/homelab/homepage      |
| dozzle          | 8096      | 8080           | https://dozzle.homelab.local          | /opt/homelab/dozzle        |
| adguard         | 8083      | 80             | https://adguard.homelab.local         | /opt/homelab/services/adguard      |
| adguard (DNS)   | 53, 853   | 53, 853        | —                                    | /opt/homelab/services/adguard      |
| freshrss        | 8084      | 80             | https://freshrss.homelab.local        | /opt/homelab/services/freshrss     |
| cyberchef       | 8085      | 80             | https://cyberchef.homelab.local       | /opt/homelab/services/cyberchef    |
| changedetection | 8086      | 5000           | https://changedetection.homelab.local | /opt/homelab/services/changedetection |
| drawio          | 8087, 8443| 8080, 8443     | https://drawio.homelab.local          | /opt/homelab/services/drawio       |
| readeck         | 8088      | 8000           | https://readeck.homelab.local         | /opt/homelab/services/readeck      |
| excalidraw      | 8089      | 80             | https://excalidraw.homelab.local      | /opt/homelab/services/excalidraw   |
| libretranslate  | 8090      | 5000           | https://libretranslate.homelab.local  | /opt/homelab/services/libretranslate |
| overleaf        | 8091      | 80             | https://overleaf.homelab.local        | /opt/homelab/services/overleaf     |
| stirling-pdf    | 8092      | 8080           | https://stirling-pdf.homelab.local    | /opt/homelab/services/stirling-pdf |
| it-tools        | 8093      | 80             | https://it-tools.homelab.local        | /opt/homelab/services/it-tools     |
| karakeep        | 8094      | 3000           | https://karakeep.homelab.local        | /opt/homelab/services/karakeep     |
| wallos          | 8282      | 80             | https://wallos.homelab.local          | /opt/homelab/services/wallos       |
| forgejo         | 3000, 2222| 3000, 22       | https://forgejo.homelab.local         | LXC 192.168.1.107: /opt/forgejo |
| n8n             | 80        | —              | https://n8n.homelab.local             | LXC 192.168.1.112          |
| nod             | 4310      | 4310           | https://nod.homelab.local | LXC 192.168.1.111: /opt/nod |

Next free port: **8097**.
