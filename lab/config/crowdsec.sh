#!/bin/bash
# CrowdSec : serveur local (LAPI) sur ADMIN01, second agent et second bloqueur sur BASTION01. Relancable.
set -eu; LAN=192.0.2.5; B=192.0.2.15; PORT=8070; C=/etc/crowdsec
CONFIANCE='"203.0.113.10","192.0.2.1","192.0.2.5","192.0.2.15","192.0.2.20","198.51.100.50"'
systemctl stop crowdsec crowdsec-firewall-bouncer 2>/dev/null || true
# 1. service local seulement : aucun envoi vers la plateforme CrowdSec
sed -i '/^    online_client:/,/credentials_path/d' $C/config.yaml
cat > $C/config.yaml.local <<Y
api: {server: {listen_uri: $LAN:$PORT, trusted_ips: [127.0.0.1, $LAN]}}
prometheus: {enabled: true, level: aggregated, listen_addr: $LAN, listen_port: 6060}
pprof: {enabled: false}
db_config: {use_wal: true, flush: {max_items: 5000, max_age: 30d}}
Y
cscli machines add ADMIN01 --auto --force --url http://$LAN:$PORT -f $C/local_api_credentials.yaml >/dev/null 2>&1
# 2. journaux surveilles
rm -f $C/acquis.yaml $C/acquis.d/*; touch $C/acquis.yaml
printf 'filenames: [/var/log/auth.log, /var/log/crowdsec-essai.log]\nlabels: {type: syslog}\n' > $C/acquis.d/ssh.yaml
printf 'filenames: [/var/log/nginx/access.log, /var/log/nginx/error.log]\nlabels: {type: nginx}\n' > $C/acquis.d/nginx.yaml
touch /var/log/crowdsec-essai.log
# 3. regles de detection ; la liste blanche d'origine ignore tout 10.0.0.0/8 et 192.168.0.0/16, donc toute l'ecole et tout le lab : elle est retiree
cscli hub update >/dev/null 2>&1; cscli collections install crowdsecurity/linux crowdsecurity/nginx >/dev/null 2>&1; cscli parsers remove crowdsecurity/whitelists --force >/dev/null 2>&1 || true
# 4. decisions : une machine de confiance est signalee, jamais bloquee ; les autres sont bloquees 4 h, puis 8 h, 12 h...
cat > $C/profiles.yaml <<Y
name: machines_de_confiance
filters: ['Alert.GetValue() in [$CONFIANCE]']
notifications: [ntfy_lab]
on_success: break
---
name: blocage
filters: ['Alert.Remediation == true && Alert.GetScope() == "Ip"']
decisions: [{type: ban, duration: 4h}]
duration_expr: "Sprintf('%dh', (GetDecisionsCount(Alert.GetValue()) + 1) * 4)"
notifications: [ntfy_lab]
on_success: break
Y
cat > $C/notifications/http.yaml <<'Y'
type: http
name: ntfy_lab
log_level: info
group_wait: 5s
format: |
  {"topic":"lab-securite","title":"CrowdSec","priority":4,"tags":["no_entry"],"message":"{{range . -}}{{.Source.Value}} : {{.Scenario}} vu par {{.MachineID}}, {{if .Decisions}}{{range .Decisions}}bloque pendant {{.Duration}}{{end}}{{else}}signale sans blocage{{end}}\n{{end -}}"}
url: http://192.0.2.20:8090/
method: POST
headers: {Content-Type: application/json}
Y
mkdir -p /etc/systemd/system/crowdsec.service.d; printf '[Service]\nMemoryMax=180M\nNice=5\n' > /etc/systemd/system/crowdsec.service.d/lab.conf
systemctl daemon-reload; crowdsec -t -c $C/config.yaml 2>&1 | grep -i 'fatal\|error' || true
systemctl enable -q crowdsec; systemctl start crowdsec; for i in $(seq 30); do cscli lapi status >/dev/null 2>&1 && break; sleep 2; done
# 5. bloqueur nftables local
bloqueur(){ cat <<Y
mode: nftables
update_frequency: 10s
log_mode: file
log_dir: /var/log/
log_level: info
api_url: http://$LAN:$PORT/
api_key: $1
deny_action: DROP
deny_log: true
deny_log_prefix: "CROWDSEC "
disable_ipv6: true
supported_decisions_types: [ban]
nftables: {ipv4: {enabled: true, set-only: false, table: crowdsec, chain: crowdsec-chain, priority: -10}, ipv6: {enabled: false}}
nftables_hooks: [input, forward]
prometheus: {enabled: false}
Y
}
umask 077; F=crowdsec-firewall-bouncer
cscli bouncers delete ADMIN01-pare-feu >/dev/null 2>&1 || true; bloqueur "$(cscli bouncers add ADMIN01-pare-feu -o raw)" > $C/bouncers/$F.yaml
cscli bouncers list -o raw | cut -d, -f1 | grep '^cs-firewall-bouncer' | xargs -r -n1 cscli bouncers delete >/dev/null 2>&1 || true
DEBIAN_FRONTEND=noninteractive dpkg --force-confold --configure -a >/dev/null 2>&1 || true
systemctl enable -q $F; systemctl restart $F
# 6. BASTION01 : agent sans serveur local, journaux SSH et Guacamole
R(){ ssh -n root@$B "$@"; }
if [ "${1:-}" != admin ]; then
T=$(mktemp -d); trap 'rm -rf $T' EXIT
cscli machines add BASTION01 --auto --force --url http://$LAN:$PORT -f $T/local_api_credentials.yaml >/dev/null 2>&1
cscli bouncers delete BASTION01-pare-feu >/dev/null 2>&1 || true; bloqueur "$(cscli bouncers add BASTION01-pare-feu -o raw)" > $T/$F.yaml
printf 'api: {server: {enable: false}}\nprometheus: {enabled: true, level: aggregated, listen_addr: %s, listen_port: 6060}\npprof: {enabled: false}\n' $B > $T/config.yaml.local
printf 'filenames: [/var/log/auth.log]\nlabels: {type: syslog}\n' > $T/ssh.yaml
printf 'source: docker\ncontainer_name: [bastion-guacamole-1]\nlabels: {type: apache-guacamole}\n' > $T/guacamole.yaml
cat > $T/lab-guacamole.yaml <<'Y'
name: lab/guacamole
description: "Echecs de connexion Guacamole 1.6 (le journal n'a pas de date complete)"
filter: "evt.Parsed.program == 'apache-guacamole'"
onsuccess: next_stage
nodes:
  - grok:
      pattern: 'Authentication attempt from \[?%{IP:source_ip}.* for user "%{DATA:username}" failed'
      apply_on: message
      statics:
        - {meta: log_type, value: apache-guacamole_failed_auth}
        - {meta: target_user, expression: evt.Parsed.username}
statics:
  - {meta: service, value: apache-guacamole}
  - {meta: source_ip, expression: evt.Parsed.source_ip}
Y
R "systemctl stop crowdsec $F; rm -f $C/acquis.yaml $C/acquis.d/*; touch $C/acquis.yaml; mkdir -p /etc/systemd/system/crowdsec.service.d; cscli hub update >/dev/null 2>&1; cscli collections install crowdsecurity/linux corvese/apache-guacamole >/dev/null 2>&1; cscli parsers remove crowdsecurity/whitelists --force >/dev/null 2>&1; true"
scp -q $T/local_api_credentials.yaml $T/config.yaml.local root@$B:$C/; scp -q $T/ssh.yaml $T/guacamole.yaml root@$B:$C/acquis.d/; scp -q $T/lab-guacamole.yaml root@$B:$C/parsers/s01-parse/; scp -q $T/$F.yaml root@$B:$C/bouncers/; scp -q /etc/systemd/system/crowdsec.service.d/lab.conf root@$B:/etc/systemd/system/crowdsec.service.d/
R "systemctl daemon-reload; systemctl enable -q crowdsec $F; systemctl restart crowdsec; DEBIAN_FRONTEND=noninteractive dpkg --force-confold --configure -a >/dev/null 2>&1; systemctl restart $F; sleep 3; systemctl is-active crowdsec $F"
fi
echo CONFIG-OK
