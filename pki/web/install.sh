#!/bin/sh
# Trust the Lab Root CA on Debian/Ubuntu:  curl -fsS http://pki.lab.local/install.sh | sudo sh
set -e
FP_EXPECTED="FE:DF:46:9B:3A:9C:A0:CA:1F:21:5E:9D:C2:3F:BC:38:06:DB:2E:DF:6A:D3:9D:DC:D0:CC:96:E3:6A:0E:2F:1F"
TMP=$(mktemp)
curl -fsS http://pki.lab.local/lab-root-ca.crt -o "$TMP"
FP=$(openssl x509 -in "$TMP" -noout -fingerprint -sha256 | cut -d= -f2)
[ "$FP" = "$FP_EXPECTED" ] || { echo "Fingerprint mismatch: $FP" >&2; rm -f "$TMP"; exit 1; }
install -m 644 "$TMP" /usr/local/share/ca-certificates/lab-root-ca.crt
rm -f "$TMP"
update-ca-certificates
echo "Lab Root CA installed."
