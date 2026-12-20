#!/bin/bash
# Bikin sertifikat lokal buat nandatanganin Lumo. Cukup sekali per Mac.
# Dengan sertifikat tetap, izin Accessibility tidak reset setiap habis build.
set -euo pipefail

NAME="Lumo Local Signing"
KEYCHAIN="$HOME/Library/Keychains/login.keychain-db"

if security find-certificate -c "$NAME" "$KEYCHAIN" >/dev/null 2>&1; then
    echo "Sertifikat \"$NAME\" sudah ada."
    exit 0
fi

umask 077
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
export P12_PASS
P12_PASS=$(/usr/bin/openssl rand -hex 24)

cat > "$TMP/cert.conf" <<CONF
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = $NAME
[ext]
basicConstraints = critical, CA:false
keyUsage = critical, digitalSignature
extendedKeyUsage = critical, codeSigning
CONF

/usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -sha256 -days 3650 \
    -config "$TMP/cert.conf" -keyout "$TMP/key.pem" -out "$TMP/cert.pem" 2>/dev/null
/usr/bin/openssl pkcs12 -export -name "$NAME" -inkey "$TMP/key.pem" -in "$TMP/cert.pem" \
    -out "$TMP/cert.p12" -passout env:P12_PASS
# -x: private key tidak bisa diekspor lagi. -T: hanya codesign yang boleh memakainya.
security import "$TMP/cert.p12" -k "$KEYCHAIN" -P "$P12_PASS" -x -T /usr/bin/codesign >/dev/null
echo "Sertifikat \"$NAME\" jadi."
