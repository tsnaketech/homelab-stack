#!/bin/sh
# Renew the Splunk (192.168.1.71) certificate from the lab step-ca when it expires in less than 30 days.
# The private key is generated on Splunk and never leaves it. Run daily from cron; use --force to renew now.
# Requires: SSH key /root/.ssh/id_ed25519_splunk (account splunk), step-ca running, /root/lab-pki/provisioner.pass
set -eu
HOST=splunk@192.168.1.71
SSH="ssh -i /root/.ssh/id_ed25519_splunk -o BatchMode=yes -o IdentitiesOnly=yes $HOST"
DIR=/opt/splunk/etc/auth/lab
DAYS=30
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT

if [ "${1:-}" != "--force" ]; then
  if $SSH "/opt/splunk/bin/splunk cmd openssl x509 -in $DIR/splunk.crt -noout -checkend $((DAYS*86400))" >/dev/null 2>&1; then
    echo "Splunk certificate valid for more than $DAYS days, nothing to do."; exit 0
  fi
fi

# 1. New key + CSR on Splunk (csr.cnf holds the names)
$SSH "cd $DIR && umask 077 && /opt/splunk/bin/splunk cmd openssl req -new -newkey rsa:2048 -nodes -keyout splunk.key.new -config csr.cnf -out splunk.csr 2>/dev/null && cat splunk.csr" > "$TMP/splunk.csr"

# 2. Sign it with step-ca (1 year)
docker cp "$TMP/splunk.csr" step-ca:/tmp/splunk.csr
docker exec -u 0 step-ca chown step:step /tmp/splunk.csr
docker exec -i step-ca sh -c 'umask 077; cat > /tmp/pp; step ca sign /tmp/splunk.csr /tmp/splunk.crt --provisioner admin --provisioner-password-file /tmp/pp --not-after 8760h -f >/dev/null 2>&1; rc=$?; rm -f /tmp/pp /tmp/splunk.csr; exit $rc' < /root/lab-pki/provisioner.pass
docker exec step-ca cat /tmp/splunk.crt > "$TMP/splunk.crt"
docker exec step-ca rm -f /tmp/splunk.crt

# 3. Install on Splunk: splunkd (leaf + encrypted key + intermediate) and splunkweb, then restart
$SSH "cat > $DIR/splunk.crt.new" < "$TMP/splunk.crt"
$SSH "set -e; cd $DIR; umask 077; O='/opt/splunk/bin/splunk cmd openssl'
  [ \"\$(\$O x509 -in splunk.crt.new -noout -modulus)\" = \"\$(\$O rsa -in splunk.key.new -noout -modulus 2>/dev/null)\" ]
  PW=\$(\$O rand -hex 24)
  \$O rsa -in splunk.key.new -aes256 -passout pass:\$PW -out key.enc 2>/dev/null
  awk '/BEGIN/{n++} n==1' splunk.crt.new > leaf.pem; awk '/BEGIN/{n++} n==2' splunk.crt.new > intermediate.pem
  cat leaf.pem key.enc intermediate.pem > server.pem
  mv splunk.crt.new splunk.crt; mv splunk.key.new splunk.key; cp splunk.crt web.crt; cp splunk.key web.key
  rm -f key.enc leaf.pem; chmod 600 server.pem splunk.* web.* intermediate.pem
  sed -i \"/^\[sslConfig\]/,/^\[/ s|^sslPassword = .*|sslPassword = \$PW|\" /opt/splunk/etc/system/local/server.conf
  /opt/splunk/bin/splunk restart --answer-yes --no-prompt >/tmp/splunk-restart.log 2>&1"

echo "Splunk certificate renewed:"
openssl x509 -in "$TMP/splunk.crt" -noout -subject -enddate
