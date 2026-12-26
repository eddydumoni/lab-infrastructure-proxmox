#!/bin/bash
# Prepare ADMIN01 : outils, DNS du lab, certificat, acces web. Relancable sans risque.
set -e; export DEBIAN_FRONTEND=noninteractive; cd "$(dirname "$0")"
IP=$(grep -oP '^IP=\K[0-9.]+' acces.sh); PC=$(grep -oP '\$\{\*:-\K[0-9.]+' acces.sh)
echo "== 1/6 Paquets"; apt-get update -q
apt-get install -yq ansible git curl unzip python3 openssl gnupg nginx libnginx-mod-stream unbound apache2-utils openssh-client dnsutils prometheus-node-exporter >/dev/null
timedatectl set-timezone Europe/Paris || true
echo "== 2/6 Cle SSH"; mkdir -p -m 700 /root/.ssh; [ -f /root/.ssh/id_ed25519 ] || ssh-keygen -q -t ed25519 -N '' -C admin01 -f /root/.ssh/id_ed25519
grep -q '192.0.2' /root/.ssh/config 2>/dev/null || printf 'Host 192.0.2.*\n  User root\n  StrictHostKeyChecking accept-new\n  LogLevel ERROR\n' >> /root/.ssh/config
echo "== 3/6 Liste des serveurs"; mkdir -p /etc/ansible; printf '[linux]\nsupervision01 ansible_host=192.0.2.20\nwazuh01 ansible_host=192.0.2.21\ngraylog01 ansible_host=192.0.2.22\ndevops01 ansible_host=192.0.2.30\nk3s01 ansible_host=192.0.2.40\n[linux:vars]\nansible_user=root\nansible_python_interpreter=/usr/bin/python3\n' > /etc/ansible/hosts
echo "== 4/6 DNS"; bash dns.sh
echo "== 5/6 Certificats"; P=/etc/nginx/pki; mkdir -p -m 700 $P
if [ ! -f $P/lab.crt ]; then ( umask 077; cd $P
 openssl req -x509 -newkey rsa:4096 -nodes -days 3650 -subj '/CN=Autorite du lab' -addext 'basicConstraints=critical,CA:TRUE' -addext 'keyUsage=critical,keyCertSign,cRLSign' -keyout ca.key -out ca.crt 2>/dev/null
 openssl req -newkey rsa:2048 -nodes -subj '/CN=lab.lab.example' -keyout lab.key -out lab.csr 2>/dev/null
 printf "subjectAltName=DNS:*.lab.example,DNS:lab.example,IP:$IP,IP:192.0.2.5\nextendedKeyUsage=serverAuth\n" > ext
 openssl x509 -req -in lab.csr -CA ca.crt -CAkey ca.key -CAcreateserial -days 820 -sha256 -extfile ext -out lab.crt 2>/dev/null ); fi
echo "== 6/6 Portail et acces web"; mkdir -p /srv/portail /srv/regles /srv/sauvegardes /var/lib/prometheus/node-exporter; chmod 700 /srv/sauvegardes
cp $P/ca.crt /srv/portail/; cp /root/.ssh/id_ed25519.pub /srv/regles/cle.pub; cp windows/*.ps1 opnsense/suricata/lab.rules config/machines.csv /srv/regles/; sed -i "s|@CLE@|$(cat /root/.ssh/id_ed25519.pub)|" /srv/regles/acces.ps1; chmod 644 /srv/regles/*
cp nginx/regles.conf /etc/nginx/conf.d/; rm -f /etc/nginx/sites-enabled/default
python3 ansible/portail.py; bash acces.sh $IP $PC >/dev/null 2>&1; python3 config/https.py; nginx -t && systemctl restart nginx
install -m 755 outils/{win,mot-de-passe-lab,telegram-lab,comptes-lab,lab-https-seulement,coffre-verrouiller,exporter-sauvegardes} /usr/local/bin/
install -m 755 outils/{lab-sauvegarde,test-restauration,veille-parefeu} /usr/local/sbin/; install -m 600 outils/lab-config.py /usr/local/lib/
echo; echo "ADMIN01 EST PRET. Cle publique a coller dans chaque nouveau serveur :"; cat /root/.ssh/id_ed25519.pub
