#!/bin/bash
# Depot officiel et paquets CrowdSec (a lancer sur ADMIN01 et sur BASTION01)
set -e; export DEBIAN_FRONTEND=noninteractive; command -v gpg >/dev/null || apt-get install -yq gnupg >/dev/null
[ -s /etc/apt/keyrings/crowdsec.gpg ] || curl -fsSL https://packagecloud.io/crowdsec/crowdsec/gpgkey | gpg --dearmor > /etc/apt/keyrings/crowdsec.gpg
echo 'deb [signed-by=/etc/apt/keyrings/crowdsec.gpg] https://packagecloud.io/crowdsec/crowdsec/any any main' > /etc/apt/sources.list.d/crowdsec.list
apt-get update -q >/dev/null; apt-get install -yq crowdsec >/dev/null 2>&1 || true; apt-get install -yq crowdsec-firewall-bouncer-nftables >/dev/null 2>&1 || true; dpkg -l | awk '/crowdsec/{print $1,$2,$3}'
