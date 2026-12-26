#!/bin/bash
# Oxidized sur BASTION01 : historique Git des configurations du pare-feu et des serveurs Linux. A lancer sur ADMIN01, relancable.
set -eu; B=192.0.2.15; cd /root/lab; R(){ ssh -n root@$B "$@"; }
R 'mkdir -p /opt/oxidized/conf/model /opt/oxidized/ssh; [ -s /opt/oxidized/conf/cle ] || ssh-keygen -q -t rsa -b 3072 -m PEM -N "" -C oxidized -f /opt/oxidized/conf/cle'
K=$(R cat /opt/oxidized/conf/cle.pub)
# 1. serveurs Linux : compte sans mot de passe, une seule commande possible
cd ansible; ansible-playbook -i hosts.yml oxidized.yml -e "cle_oxidized='$K'" | tail -12; cd ..
# 2. OPNsense : cle limitee a la lecture de config.xml
scp -q opnsense/cle-oxidized.php root@192.0.2.1:/tmp/; ssh -n root@192.0.2.1 "php /tmp/cle-oxidized.php '$(echo "from=\"$B\",restrict,command=\"cat /conf/config.xml\" $K" | base64 -w0)'; rm /tmp/cle-oxidized.php"
# 3. fichiers d'Oxidized
T=$(mktemp -d); trap 'rm -rf $T' EXIT
{ echo "192.0.2.1:labopnsense:FW-OPNSENSE:root"; for m in 5:ADMIN01 15:BASTION01 20:SUPERVISION01 21:WAZUH01 22:GRAYLOG01 30:DEVOPS01 40:K3S01; do echo "192.0.2.${m%%:*}:etatlinux:${m#*:}:oxidized"; done; } > $T/router.db
cat > $T/config <<'Y'
---
username: oxidized
password: inutilise
model: etatlinux
interval: 3600
threads: 2
use_max_threads: false
timeout: 60
timelimit: 150
retries: 2
prompt: !ruby/regexp /^([\w.@-]+[#>]\s?)$/
crash: {directory: /home/oxidized/.config/oxidized/crashes, hostnames: false}
vars: {ssh_keys: /home/oxidized/.config/oxidized/cle, auth_methods: [publickey], remove_secret: true}
extensions: {oxidized-web: {load: true, listen: 0.0.0.0, port: 8888}}
pid: /tmp/oxidized.pid
input: {default: ssh, debug: false, ssh: {secure: true}}
output: {default: git, clean_obsolete_nodes: true, git: {single_repo: true, user: Oxidized, email: oxidized@lab.example, repo: /home/oxidized/.config/oxidized/configs.git}}
source: {default: csv, csv: {file: /home/oxidized/.config/oxidized/router.db, delimiter: !ruby/regexp /:/, map: {name: 0, model: 1, group: 2, username: 3}}}
hooks:
  changement: {type: exec, events: [post_store], async: true, timeout: 30, cmd: 'curl -s -m 20 -H "Title: Configuration modifiee : $OX_NODE_GROUP" -H "Tags: memo" -d "Nouvelle version enregistree par Oxidized." http://192.0.2.20:8090/lab-alertes'}
  echec: {type: exec, events: [node_fail], async: true, timeout: 30, cmd: 'curl -s -m 20 -H "Title: Oxidized ne lit plus $OX_NODE_GROUP" -H "Tags: warning" -d "Etat : $OX_JOB_STATUS" http://192.0.2.20:8090/lab-alertes'}
Y
cat > $T/etatlinux.rb <<'Y'
class EtatLinux < Oxidized::Model
  using Refinements
  comment '# '
  cmd 'etat'
  cfg :ssh do
    exec true
  end
end
Y
cat > $T/labopnsense.rb <<'Y'
class LabOpnsense < Oxidized::Model
  using Refinements
  cmd 'config' do |cfg|
    cfg.gsub!(/\s*<revision>.*?<\/revision>/m, '')
    cfg.gsub!(/<(password|passwd|secret|prv|privkey|psk|pre-shared-key|key|token|apikey|authorizedkeys|rocommunity|community|otp_seed|bindpw|ldap_bindpw)>[^<]+</, '<\1>[retire]<')
    cfg
  end
  cfg :ssh do
    exec true
  end
end
Y
cat > $T/compose.yml <<'Y'
name: oxidized
services:
  oxidized:
    image: oxidized/oxidized:1.0.0
    restart: unless-stopped
    mem_limit: 220m
    environment: {TZ: Europe/Paris}
    ports: ["192.0.2.15:8888:8888"]
    volumes: ["./conf:/home/oxidized/.config/oxidized", "./ssh:/home/oxidized/.ssh"]
    logging: {options: {max-size: 5m, max-file: "2"}}
Y
# empreintes des serveurs, lues par la connexion deja verifiee d'ADMIN01
for i in 15 20 21 22 30 40; do ssh -n root@192.0.2.$i 'cat /etc/ssh/ssh_host_*_key.pub' | awk -v h=192.0.2.$i '{print h,$1,$2}'; done > $T/known_hosts
awk '{print "192.0.2.5",$1,$2}' /etc/ssh/ssh_host_*_key.pub >> $T/known_hosts; ssh -n root@192.0.2.1 'cat /conf/sshd/ssh_host_*_key.pub' | awk '{print "192.0.2.1",$1,$2}' >> $T/known_hosts
scp -q $T/router.db $T/config root@$B:/opt/oxidized/conf/; scp -q $T/*.rb root@$B:/opt/oxidized/conf/model/; scp -q $T/known_hosts root@$B:/opt/oxidized/ssh/; scp -q $T/compose.yml root@$B:/opt/oxidized/
# 4. mesures pour Prometheus
scp -q outils/oxidized-mesures root@$B:/usr/local/sbin/; R 'chmod 755 /usr/local/sbin/oxidized-mesures; echo "*/5 * * * * root /usr/local/sbin/oxidized-mesures" > /etc/cron.d/oxidized-mesures; chmod 600 /etc/cron.d/oxidized-mesures'
R 'cd /opt/oxidized; chown -R 30000:30000 conf ssh; chmod 700 conf ssh; docker compose pull -q; docker compose up -d --force-recreate 2>&1 | tail -1'
echo OXIDIZED-OK
