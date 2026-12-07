#!/bin/sh
# Crea la CA propia y el certificado de Vaultwarden.
# Ejecutar en la NAS por SSH como root (sudo -i):  sh crear-certificados.sh
# Antes, cambia estos cuatro valores:
VOLUMEN="volume1"          # volume1 o volume2, donde esta la carpeta docker
IP="192.168.1.100"         # IP fija de la NAS
NOMBRE_CA="NAS-EMPRESA CA" # Nombre de la CA, por ejemplo "NAS-OFICINA CA"
ORG="MiEmpresa"            # Nombre de la empresa, sin espacios raros

set -e
BASE="/$VOLUMEN/docker/vaultwarden"
mkdir -p "$BASE/data" "$BASE/certs" "$BASE/ca-privada"

cd "$BASE/ca-privada"
if [ -f ca.key ]; then
  echo "Ya existe una CA en $BASE/ca-privada. No se crea otra (los equipos ya confian en ella)."
else
  openssl genrsa -out ca.key 4096
  openssl req -x509 -new -nodes -key ca.key -sha256 -days 3650 -out ../certs/ca.crt -subj "/C=ES/O=$ORG/CN=$NOMBRE_CA"
fi

cd "$BASE/certs"
printf "basicConstraints=CA:FALSE\nkeyUsage=digitalSignature,keyEncipherment\nextendedKeyUsage=serverAuth\nsubjectAltName=IP:$IP\n" > vault.ext
openssl req -new -nodes -newkey rsa:2048 -keyout vault.key -out vault.csr -subj "/C=ES/O=$ORG/CN=$IP"
openssl x509 -req -in vault.csr -CA ca.crt -CAkey ../ca-privada/ca.key -CAcreateserial -CAserial ../ca-privada/ca.srl -out vault.crt -days 825 -sha256 -extfile vault.ext

echo ""
echo "Comprobacion:"
ls
openssl x509 -in vault.crt -noout -enddate
openssl x509 -in vault.crt -noout -text | grep -A1 "Subject Alternative"
openssl x509 -in ca.crt -noout -text | grep -A1 "Basic Constraints"
echo ""
echo "Listo. Debe salir IP Address:$IP y CA:TRUE."
echo "El aviso 'Can't load /root/.rnd into RNG' no importa."
