# Coffre-fort de mots de passe Vaultwarden sur BASTION01, en HTTPS par ADMIN01
set -e
ssh root@192.0.2.15 bash <<'S'
set -e; mkdir -p /opt/coffre; cat > /opt/coffre/compose.yml <<'C'
services:
  vaultwarden:
    image: vaultwarden/server:latest-alpine
    restart: unless-stopped
    mem_limit: 160m
    env_file: [reglages.env]
    ports: ["8200:80"]
    volumes: ["donnees:/data"]
volumes: {donnees: {}}
C
[ -f /opt/coffre/reglages.env ] || printf 'DOMAIN=https://198.51.100.50:18200\nSIGNUPS_ALLOWED=true\nINVITATIONS_ALLOWED=false\nSHOW_PASSWORD_HINT=false\nTZ=Europe/Paris\nLOG_LEVEL=warn\n' > /opt/coffre/reglages.env
cd /opt/coffre; docker compose up -d </dev/null 2>&1 | tail -1
S
grep -q '8200:' /root/lab/config/https.py 2>/dev/null || sed -i "s/^S = {/S = {8200: '192.0.2.15:8200', /" /root/lab/config/https.py; python3 /root/lab/config/https.py; nginx -t 2>&1 | tail -1; systemctl reload nginx
grep -q 18200 /root/lab/ansible/lab.nft.j2 || sed -i 's/ 18090, 19000/ 18090, 18200, 19000/' /root/lab/ansible/lab.nft.j2
cd /root/lab/ansible; ansible-playbook -i hosts.yml parefeu.yml -l admin01 | grep -E 'fatal|ok='
sleep 5; curl -s --cacert /srv/portail/ca.crt -o /dev/null -w 'coffre %{http_code}\n' https://198.51.100.50:18200/
