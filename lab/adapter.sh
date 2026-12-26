#!/bin/bash
# Remplace les adresses fictives du depot par les adresses reelles. A lancer une seule fois, avant toute installation.
# Usage : bash adapter.sh IP_ADMIN01 IP_WAN_OPNSENSE PASSERELLE IP_DU_POSTE PREFIXE_PRIVE
# Exemple : bash adapter.sh 192.168.1.50 192.168.1.51 192.168.1.1 192.168.1.10 192.168.50
set -eu
[ $# = 5 ] || { sed -n 3,4p "$0"; exit 1; }
for i in "${@:1:4}" "$5.0"; do [[ $i =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] || { echo "Adresse incorrecte : $i"; exit 1; }; done
cd "$(dirname "$0")"
IFS=. read -r a b c <<< "$5"
R="${1%.*}.0"   # reseau externe, suppose en /24
grep -rlI --exclude=adapter.sh -E '198\\?\.51\\?\.100|203\.0\.113\.10|192\\?\.0\\?\.2\b|2\.0\.192\.in-addr' . | xargs -r sed -i \
  -e "s/198\.51\.100\.50\b/$1/g" -e "s/198\.51\.100\.254\b/$2/g" -e "s/198\.51\.100\.1\b/$3/g" -e "s/198\.51\.100\.0\b/$R/g" \
  -e "s/198\\\\\.51\\\\\.100\\\\\.50/${1//./\\\\\\.}/g" -e "s/203\.0\.113\.10\b/$4/g" \
  -e "s/2\.0\.192\.in-addr/$c.$b.$a.in-addr/g" -e "s/192\\\\\.0\\\\\.2\b/${5//./\\\\\\.}/g" -e "s/192\.0\.2\b/$5/g"
echo "Adresses remplacees : ADMIN01=$1 OPNsense=$2 passerelle=$3 poste=$4 reseau prive=$5.0/24"
