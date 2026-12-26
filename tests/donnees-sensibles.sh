#!/bin/bash
# Refuse toute adresse privee inattendue et tout secret oublie dans le depot
cd "$(dirname "$0")/.." || exit 1
E=0
IP=$(grep -rnIoE '\b(10|172\.(1[6-9]|2[0-9]|3[01])|192\.168)(\.[0-9]{1,3}){2,3}\b' --exclude-dir=.git . \
  | grep -vE ':(10\.0\.0\.0|10\.42\.0\.0|172\.16\.0\.0|192\.168\.0\.0|192\.168\.50|192\.168\.1\.(1|10|50|51))$')
[ -z "$IP" ] || { echo "Adresses privees trouvees :"; echo "$IP"; E=1; }
S=$(grep -rnIlE 'BEGIN [A-Z ]*PRIVATE KEY-----$|glpat-[A-Za-z0-9_-]{20}|glrt-[A-Za-z0-9_-]{20}|ghp_[A-Za-z0-9]{30}|[0-9]{9,10}:AA[A-Za-z0-9_-]{30}' --exclude-dir=.git .)
[ -z "$S" ] || { echo "Secrets possibles :"; echo "$S"; E=1; }
[ $E = 0 ] && echo "Aucune adresse reelle ni aucun secret"
exit $E
