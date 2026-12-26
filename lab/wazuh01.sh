set -eu; export DEBIAN_FRONTEND=noninteractive LC_ALL=C.UTF-8; timedatectl set-timezone Europe/Paris || true
apt-get update -q; apt-get install -yq curl ca-certificates gnupg openssl jq
S=/root/secrets.env; touch $S; chmod 600 $S; gen(){ grep -q "^$1=" $S || echo "$1=$(openssl rand -hex ${2:-16})" >> $S; }
docker_install(){ command -v docker >/dev/null || curl -fsSL https://get.docker.com | sh; }
grep -q cti.wazuh.com /etc/hosts || echo '127.0.0.1 cti.wazuh.com' >> /etc/hosts
cd /root; curl -fsSO https://packages.wazuh.com/4.14/wazuh-install.sh
bash wazuh-install.sh -a -i -o
sed -i '/<vulnerability-detection>/,/<\/vulnerability-detection>/s#<enabled>yes#<enabled>no#' /var/ossec/etc/ossec.conf; systemctl restart wazuh-manager; echo INSTALL-OK
