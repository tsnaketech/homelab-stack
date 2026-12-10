# VM / LXC initialization

Generic checklist to prepare a new Debian VM or LXC to host a Docker Compose stack, managed over SSH by a dedicated service account.

Commands are written for **Debian 12 (bookworm) / 13 (trixie)**. Run each block where its heading says:

- **[admin]** on the admin machine (`homelab`, 192.168.1.100), as root
- **[target]** on the new machine, as root (Proxmox console or `pct enter <id>`)

---

## 0. Variables

Set these once per machine, in every shell you use (admin and target).

```bash
APP=nod                    # application / service account name
TARGET_IP=192.168.1.111    # IP of the new machine
APP_USER=$APP              # account used to manage the stack
APP_DIR=/opt/$APP          # stack directory
KEY=~/.ssh/id_ed25519_$APP # SSH key on the admin machine
```

**Proxmox LXC only:** enable `nesting=1` in the container options (Options → Features) before installing Docker. For an unprivileged container, also enable `keyctl=1`.

---

## 1. Check the OS version — [target]

```bash
cat /etc/debian_version
. /etc/os-release && echo "$PRETTY_NAME ($VERSION_CODENAME)"
uname -r
dpkg --print-architecture
```

Expected: `13.x` / `trixie` (or `12.x` / `bookworm`), `amd64` or `arm64`.

---

## 2. Check resources — [target]

```bash
echo "CPU : $(nproc) vCPU"
free -h | awk 'NR==2 {print "RAM : " $2 " total, " $7 " available"}'
df -h / | awk 'NR==2 {print "Disk: " $2 " total, " $4 " free (" $5 " used)"}'
ip -4 -br addr show scope global
ping -c1 -W2 1.1.1.1 >/dev/null && echo "Internet: OK" || echo "Internet: FAIL"
getent hosts deb.debian.org >/dev/null && echo "DNS: OK" || echo "DNS: FAIL"
timedatectl 2>/dev/null | grep -E 'Time zone|synchronized' || date
```

Compare with the application requirements before going further.

Set the time zone if needed:

```bash
timedatectl set-timezone Europe/Paris 2>/dev/null || ln -sf /usr/share/zoneinfo/Europe/Paris /etc/localtime
```

---

## 3. Base packages — [target]

```bash
apt-get update && apt-get full-upgrade -y
apt-get install -y ca-certificates curl git openssl openssh-server
systemctl enable --now ssh
```

---

## 4. Create the service account — [target]

```bash
adduser --disabled-password --gecos "" "$APP_USER"
id "$APP_USER"
```

The account has no password: login is by SSH key only. Do not add it to `sudo` unless needed (temporarily).

---

## 5. Create the SSH key — [admin]

One key per machine, named after the application.

```bash
[ -e "$KEY" ] || ssh-keygen -t ed25519 -N '' -C "$APP@homelab" -f "$KEY"
chmod 600 "$KEY"
cat "$KEY.pub"
```

Copy the printed public key (`ssh-ed25519 AAAA… <app>@homelab`).

---

## 6. Add the key to the account — [target]

Replace `<PUBLIC_KEY>` with the line printed in step 5.

```bash
PUBKEY='<PUBLIC_KEY>'
install -d -m 700 -o "$APP_USER" -g "$APP_USER" /home/$APP_USER/.ssh
echo "$PUBKEY" >> /home/$APP_USER/.ssh/authorized_keys
chown "$APP_USER:$APP_USER" /home/$APP_USER/.ssh/authorized_keys
chmod 600 /home/$APP_USER/.ssh/authorized_keys
```

Show the host key fingerprint, to check it from the admin machine in step 10:

```bash
ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
```

---

## 7. Install Docker — [target]

Official Docker repository (the Debian codename is detected automatically).

```bash
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
  > /etc/apt/sources.list.d/docker.list
apt-get update
apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
systemctl enable --now docker
docker run --rm hello-world && docker image rm hello-world
```

---

## 8. Add the account to the docker group — [target]

```bash
usermod -aG docker "$APP_USER"
id "$APP_USER"   # must list "docker"
```

> Being in the `docker` group is equivalent to root access on the machine. Only add trusted accounts.

---

## 9. Create the stack directory in /opt — [target]

```bash
install -d -m 755 -o "$APP_USER" -g "$APP_USER" "$APP_DIR"
ls -ld "$APP_DIR"
```

Expected layout once deployed:

```
/opt/<app>/
├── docker-compose.yml
├── .env            # real values, never committed
├── .env.example    # documented template (cp .env.example .env)
└── data/           # persistent data (relative ./data mounts)
```

---

## 10. Verify from the admin machine — [admin]

If the machine was re-created with the same IP, drop the old host key first:

```bash
ssh-keygen -R "$TARGET_IP"
```

Then connect, compare the host key fingerprint with step 6, and check everything:

```bash
ssh -i "$KEY" -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new "$APP_USER@$TARGET_IP" '
  . /etc/os-release; echo "OS     : $PRETTY_NAME"
  echo "User   : $(id)"
  echo "CPU    : $(nproc) vCPU"
  free -h | awk "NR==2 {print \"RAM    : \" \$2 \" total, \" \$7 \" available\"}"
  df -h / | awk "NR==2 {print \"Disk   : \" \$4 \" free / \" \$2}"
  echo "Docker : $(docker --version)"
  echo "Compose: $(docker compose version)"
  docker run --rm hello-world >/dev/null 2>&1 && echo "Docker run: OK" && docker image rm hello-world >/dev/null
  ls -ld '"$APP_DIR"'
'
```

All lines must succeed, the account must be in the `docker` group, and `/opt/<app>` must belong to it.

---

## 11. After deployment — [admin]

- **Traefik**: add `/opt/homelab/traefik/config/dynamic/<app>.yaml` pointing to `http://<TARGET_IP>:<port>`.
- **Homepage**: add the service to `/opt/homelab/homepage/config/services.yaml`.
- **Dozzle**: deploy an agent in `/opt/dozzle-agent` on the target (same version as the main Dozzle), then add `<TARGET_IP>:7007` to `DOZZLE_REMOTE_AGENT` in `/opt/homelab/dozzle/.env`.
- **Docs**: record the machine and its ports in `/opt/homelab/services/PORTS.md`.
- **Proxmox**: take a snapshot / schedule a backup of the new CT or VM.

---

## 12. Shell and Vim config (optional) — [admin], then [target]

Same `.bashrc`, `.bash_aliases` and Vim settings as on `homelab`, from `/opt/homelab/dotfiles/`.

[admin] send the files to the account's home:

```bash
scp -i "$KEY" -o IdentitiesOnly=yes /opt/homelab/dotfiles/{bashrc,bash_aliases,vimrc.local} "$APP_USER@$TARGET_IP:"
```

[target] install them for root and the account (`vimrc.local` applies to every user):

```bash
cd /home/$APP_USER
apt-get install -y vim
for h in /root /home/$APP_USER; do
  install -m 644 bashrc "$h/.bashrc"
  install -m 644 bash_aliases "$h/.bash_aliases"
done
chown "$APP_USER:$APP_USER" /home/$APP_USER/.bashrc /home/$APP_USER/.bash_aliases
install -m 644 vimrc.local /etc/vim/vimrc.local
rm bashrc bash_aliases vimrc.local
```

## Removing access

To revoke the admin machine's access later, on the target:

```bash
sed -i '/<app>@homelab$/d' /home/$APP_USER/.ssh/authorized_keys
```
