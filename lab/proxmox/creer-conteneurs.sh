#!/bin/bash
# Pour TON propre Proxmox (acces root a l'hote) : cree les 6 conteneurs. 
# Usage : bash creer-conteneurs.sh cle.pub     (cle publique autorisee a se connecter)
set -e; CLE=$1; [ -s "$CLE" ] || { echo "Indiquer le fichier de la cle publique"; exit 1; }
STOCK=local-lvm; PONT_WAN=vmbr0; PONT_LAB=vmbr1; IP_ADMIN=198.51.100.50/24; PASSERELLE=198.51.100.1
pveam update >/dev/null; M=$(pveam available --section system | awk '/debian-13-standard/{print $2}' | tail -1); [ -f /var/lib/vz/template/cache/$M ] || pveam download local $M
c(){ pct status $1 >/dev/null 2>&1 && { echo "$1 existe deja, ignore"; return; }; pct create $1 local:vztmpl/$M --hostname $2 --memory $3 --swap $4 --rootfs $STOCK:$5 --cores 2 --unprivileged 1 --features nesting=1 --onboot 1 --startup order=$6 --ssh-public-keys $CLE --searchdomain lab.example "${@:7}"; pct start $1; echo "$1 $2 cree"; }
L(){ echo "name=eth0,bridge=$PONT_LAB,ip=192.0.2.$1/24,gw=192.0.2.1"; }
c 111 ADMIN01 512 512 16 2 --nameserver '192.0.2.5 8.8.8.8' --net0 "name=eth0,bridge=$PONT_WAN,ip=$IP_ADMIN,gw=$PASSERELLE" --net1 "name=eth1,bridge=$PONT_LAB,ip=192.0.2.5/24"
[ "${2:-}" = tout ] || { echo "ADMIN01 cree. Relancer avec : bash creer-conteneurs.sh cle.pub tout, une fois OPNsense en service."; exit 0; }
c 121 BASTION01 768 512 16 4 --nameserver 192.0.2.5 --net0 "$(L 15)"
c 116 SUPERVISION01 3328 2048 40 5 --nameserver 192.0.2.5 --net0 "$(L 20)"
c 117 WAZUH01 2816 1024 30 6 --nameserver 192.0.2.5 --net0 "$(L 21)"
c 118 GRAYLOG01 3072 1024 30 7 --nameserver 192.0.2.5 --net0 "$(L 22)"
c 119 DEVOPS01 4352 2048 40 8 --nameserver 192.0.2.5 --net0 "$(L 30)"
