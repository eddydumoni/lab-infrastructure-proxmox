#!/bin/bash
# Configure OPNsense depuis ADMIN01.   base : regles, DNS, journaux, Suricata    complet : mesures, Wazuh, regles du lab, memoire
cd "$(dirname "$0")"; F=root@192.0.2.1; ENV(){ scp -q "$1" $F:/tmp/x.php && ssh -n $F 'php /tmp/x.php; rm /tmp/x.php'; }
dhcp(){ ssh -n $F 'sockstat -l | grep -E ":67 |:547 |dnsmasq|kea" && echo "ATTENTION : UN SERVEUR DHCP TOURNE, NE PAS BRANCHER LA CARTE WAN" || echo "Aucun serveur DHCP : OK"'; }
case $1 in
base) ENV op2.php; dhcp; echo "Redemarrer maintenant : ssh $F reboot   puis : bash installer.sh dhcp";;
dhcp) dhcp;;
complet) ssh -n $F 'pkg install -y os-node_exporter os-net-snmp' | tail -2
  ssh -n root@192.0.2.20 '. /root/secrets.env; echo $SNMP_COMMUNITY' > /tmp/.c; scp -q op3.php $F:/tmp/; ssh $F 'php /tmp/op3.php; rm /tmp/op3.php' < /tmp/.c; rm /tmp/.c
  ENV op4.php; scp -q suricata/lab.xml $F:/usr/local/opnsense/scripts/suricata/metadata/rules/; ENV op5.php; ENV op6.php; scp -q swap.sh $F:/tmp/; ssh -n $F 'sh /tmp/swap.sh; rm /tmp/swap.sh'
  dhcp; echo "Redemarrer : ssh $F reboot   puis, 3 minutes apres : veille-parefeu regles";;
*) echo "Usage : bash installer.sh base | dhcp | complet";;
esac
