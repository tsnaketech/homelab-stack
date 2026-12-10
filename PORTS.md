# Service ports and URLs

Host: `192.168.1.100` — Traefik reverse proxy: `https://<service>.lab.local` (lab PKI / step-ca, see `COMMANDS.md`)

| Service         | Host port | Container port | Traefik URL                          | Directory                  |
|-----------------|-----------|----------------|--------------------------------------|----------------------------|
| traefik (dash)  | 8888      | 8080           | https://traefik.lab.local         | /opt/homelab/traefik               |
| arcane          | 3552      | 3552           | https://arcane.lab.local          | /opt/homelab/arcane                |
| homepage        | 8095      | 3000           | https://homepage.lab.local        | /opt/homelab/homepage      |
| dozzle          | 8096      | 8080           | https://dozzle.lab.local          | /opt/homelab/dozzle        |
| step-ca (ACME) | 8097      | 9000           | https://192.168.1.100:8097 (direct, no Traefik) | /opt/homelab/pki |
| pki (page)      | 8098      | 80             | http://pki.lab.local (also https)    | /opt/homelab/pki           |
| adguard         | 8083      | 80             | https://adguard.lab.local         | /opt/homelab/services/adguard      |
| adguard (DNS)   | 53, 853   | 53, 853        | —                                    | /opt/homelab/services/adguard      |
| freshrss        | 8084      | 80             | https://freshrss.lab.local        | /opt/homelab/services/freshrss     |
| cyberchef       | 8085      | 80             | https://cyberchef.lab.local       | /opt/homelab/services/cyberchef    |
| changedetection | 8086      | 5000           | https://changedetection.lab.local | /opt/homelab/services/changedetection |
| drawio          | 8087, 8443| 8080, 8443     | https://drawio.lab.local          | /opt/homelab/services/drawio       |
| readeck         | 8088      | 8000           | https://readeck.lab.local         | /opt/homelab/services/readeck      |
| excalidraw      | 8089      | 80             | https://excalidraw.lab.local      | /opt/homelab/services/excalidraw   |
| libretranslate  | 8090      | 5000           | https://libretranslate.lab.local  | /opt/homelab/services/libretranslate |
| overleaf        | 8091      | 80             | https://overleaf.lab.local        | /opt/homelab/services/overleaf     |
| stirling-pdf    | 8092      | 8080           | https://stirling-pdf.lab.local    | /opt/homelab/services/stirling-pdf |
| it-tools        | 8093      | 80             | https://it-tools.lab.local        | /opt/homelab/services/it-tools     |
| karakeep        | 8094      | 3000           | https://karakeep.lab.local        | /opt/homelab/services/karakeep     |
| wallos          | 8282      | 80             | https://wallos.lab.local          | /opt/homelab/services/wallos       |
| fifty-fifty     | 8099      | 3000           | https://fifty-fifty.lab.local     | /opt/homelab/services/fifty-fifty  |
| forgejo         | 3000, 2222| 3000, 22       | https://forgejo.lab.local         | LXC 192.168.1.107: /opt/forgejo |
| n8n             | 80        | —              | https://n8n.lab.local             | LXC 192.168.1.112          |
| nod             | 4310      | 4310           | https://nod.lab.local | LXC 192.168.1.111: /opt/nod |
| syncthing       | 8384, 22000 tcp/udp, 21027 udp | — | https://syncthing.lab.local | LXC 192.168.1.102: /opt/syncthing |
| splunk (web)    | 8000      | —              | https://splunk.lab.local          | LXC 192.168.1.71: /opt/splunk |
| splunk (API)    | 8089      | —              | https://api.splunk.lab.local      | LXC 192.168.1.71: /opt/splunk |
| splunk (HEC)    | 8088      | —              | — (direct, HTTPS lab cert)        | LXC 192.168.1.71: /opt/splunk |
| splunk (S2S)    | 9999      | —              | — (forwarders, plain TCP)         | LXC 192.168.1.71: /opt/splunk |
| splunk (syslog) | 5515-5518 tcp/udp, 10000 tcp | — | — (Juniper switch, FortiGate, Stormshield, VMware, Juniper) | LXC 192.168.1.71: /opt/splunk |
| splunk (KV store) | 8191    | —              | — (internal)                      | LXC 192.168.1.71: /opt/splunk |

Next free port: **8100**.
