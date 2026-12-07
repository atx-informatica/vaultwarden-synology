#!/bin/sh
# Renueva el certificado de Vaultwarden con la misma CA (los equipos no necesitan nada nuevo).
# Ejecutar en la NAS por SSH como root (sudo -i):  sh renovar-certificado.sh
VOLUMEN="volume1"   # volume1 o volume2
IP="192.168.1.100"  # IP fija de la NAS
ORG="MiEmpresa"

set -e
cd "/$VOLUMEN/docker/vaultwarden/certs"
openssl req -new -nodes -newkey rsa:2048 -keyout vault.key -out vault.csr -subj "/C=ES/O=$ORG/CN=$IP"
openssl x509 -req -in vault.csr -CA ca.crt -CAkey ../ca-privada/ca.key -CAserial ../ca-privada/ca.srl -out vault.crt -days 825 -sha256 -extfile vault.ext
openssl x509 -in vault.crt -noout -enddate
echo "Ahora: reiniciar el proyecto vaultwarden en Container Manager,"
echo "volver a importar el certificado en el DSM si lo usa,"
echo "rehacer la regla de ESET en los equipos que la tengan y desactivar SSH."
