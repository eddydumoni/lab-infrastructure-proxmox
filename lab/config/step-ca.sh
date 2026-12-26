#!/bin/bash
# step-ca sur ADMIN01 : autorite intermediaire signee par la racine du lab, ACME et regles d'emission. Relancable.
set -eu; export STEPPATH=/etc/step-ca DEBIAN_FRONTEND=noninteractive; P=/etc/nginx/pki; IP=198.51.100.50; LAN=192.0.2.5
if ! command -v step-ca >/dev/null; then
  curl -fsSL https://packages.smallstep.com/keys/apt/repo-signing-key.gpg -o /etc/apt/keyrings/smallstep.asc
  printf 'Types: deb\nURIs: https://packages.smallstep.com/stable/debian\nSuites: debs\nComponents: main\nSigned-By: /etc/apt/keyrings/smallstep.asc\n' > /etc/apt/sources.list.d/smallstep.sources
  apt-get update -q >/dev/null; apt-get install -yq --no-install-recommends step-cli step-ca jq >/dev/null
fi
id step >/dev/null 2>&1 || useradd --system --home /etc/step-ca --shell /usr/sbin/nologin step
# la cle racine quitte le dossier de nginx : elle ne sert plus qu'a creer une autorite intermediaire
install -d -m 700 /root/ac-racine; [ -f $P/ca.key ] && mv $P/ca.key /root/ac-racine/; cp $P/ca.crt /root/ac-racine/
( umask 077; mkdir -p /etc/step-ca; cd /etc/step-ca
  for f in password.txt provisioner.txt; do [ -s $f ] || openssl rand -base64 36 | tr -d '\n' > $f; done
  [ -f config/ca.json ] || step ca init --deployment-type standalone --name 'Lab' --dns ca.lab.example --dns $LAN --address $LAN:9443 --root $P/ca.crt --key /root/ac-racine/ca.key --provisioner admin --acme --password-file password.txt --provisioner-password-file provisioner.txt )
C=/etc/step-ca/config/ca.json
jq --arg ip $IP --arg m $LAN:9095 '.metricsAddress=$m | .authority.claims={minTLSCertDuration:"5m",defaultTLSCertDuration:"720h",maxTLSCertDuration:"2160h",allowRenewalAfterExpiry:true} | .authority.policy={x509:{allow:{dns:["*.lab.example","lab.example"],ip:["192.0.2.0/24",$ip]},allowWildcardNames:true}}' $C > $C.n && mv $C.n $C
rm -f /etc/step-ca/secrets/root_ca_key; chown -R step:step /etc/step-ca; chmod 700 /etc/step-ca
cat > /etc/systemd/system/step-ca.service <<'U'
[Unit]
Description=Autorite de certification step-ca
After=network-online.target
Wants=network-online.target
[Service]
User=step
Group=step
Environment=STEPPATH=/etc/step-ca
WorkingDirectory=/etc/step-ca
ExecStart=/usr/bin/step-ca config/ca.json --password-file password.txt
ExecReload=/bin/kill -HUP $MAINPID
Restart=on-failure
RestartSec=5
MemoryMax=250M
NoNewPrivileges=yes
ProtectSystem=full
ProtectHome=true
PrivateTmp=true
ReadWritePaths=/etc/step-ca
[Install]
WantedBy=multi-user.target
U
systemctl daemon-reload; systemctl enable -q step-ca; systemctl restart step-ca
for i in $(seq 20); do step ca health --ca-url https://$LAN:9443 --root $P/ca.crt >/dev/null 2>&1 && break; sleep 2; done; step ca health --ca-url https://$LAN:9443 --root $P/ca.crt
# certificat du lab : 90 jours, renouvele chaque nuit des qu'il reste moins de 30 jours
install -m 755 /root/lab/outils/lab-certificat /usr/local/sbin/
printf '[Unit]\nDescription=Renouvellement du certificat du lab\nAfter=step-ca.service\n[Service]\nType=oneshot\nExecStart=/usr/local/sbin/lab-certificat renouveler\n' > /etc/systemd/system/lab-certificat.service
printf '[Unit]\nDescription=Renouvellement quotidien du certificat du lab\n[Timer]\nOnCalendar=*-*-* 05:40\nPersistent=true\n[Install]\nWantedBy=timers.target\n' > /etc/systemd/system/lab-certificat.timer
systemctl daemon-reload; lab-certificat creer; systemctl enable --now -q lab-certificat.timer; echo STEP-CA-OK
