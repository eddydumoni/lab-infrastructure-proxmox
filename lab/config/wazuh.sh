set -e; cd /root/lab/ansible/wazuh; H=root@192.0.2.21
scp -q lab_decoder.xml $H:/var/ossec/etc/decoders/; scp -q lab_ids.xml $H:/var/ossec/etc/rules/
ssh -n $H 'for g in linux windows bastion; do /var/ossec/bin/agent_groups -a -g $g -q >/dev/null 2>&1 || true; done'
scp -q linux.conf $H:/var/ossec/etc/shared/linux/agent.conf; scp -q windows.conf $H:/var/ossec/etc/shared/windows/agent.conf; scp -q bastion.conf $H:/var/ossec/etc/shared/bastion/agent.conf; scp -q defaut.conf $H:/var/ossec/etc/shared/default/agent.conf
ssh $H bash <<'S'
set -e
cd /var/ossec
chown wazuh:wazuh etc/decoders/lab_decoder.xml etc/rules/lab_ids.xml etc/shared/*/agent.conf; chmod 660 etc/decoders/lab_decoder.xml etc/rules/lab_ids.xml etc/shared/*/agent.conf
id(){ bin/manage_agents -l | sed -n "s/.*ID: \([0-9]*\), Name: $1,.*/\1/Ip"; }
for n in admin01 supervision01 graylog01 devops01 k3s01 bastion01; do bin/agent_groups -a -i $(id $n) -g linux -q; done
[ -z "$(id srv-ad01)" ] || bin/agent_groups -a -i $(id srv-ad01) -g windows -q; bin/agent_groups -a -i $(id bastion01) -g bastion -q
grep -q 'connection>syslog' etc/ossec.conf || sed -i '0,/<remote>/s##<remote>\n    <connection>syslog</connection>\n    <port>514</port>\n    <protocol>udp</protocol>\n    <allowed-ips>192.0.2.1</allowed-ips>\n    <local_ip>192.0.2.21</local_ip>\n  </remote>\n\n  <remote>#' etc/ossec.conf
bin/verify-agent-conf | grep -iE 'error|OK|valid' | head -5
bin/wazuh-analysisd -t && systemctl restart wazuh-manager
printf 'Dec 26 06:10:00 fw-opnsense.lab.example suricata[123]: [1:2033967:2] ET HUNTING Observed Telegram API Domain [Classification: Misc activity] [Priority: 3] {TCP} 192.0.2.20:4321 -> 149.154.167.220:443\nDec 26 06:10:00 fw suricata[123]: [1:1:2] ET TEST Exemple [Classification: Test] [Priority: 1] {TCP} 192.0.2.50:4321 -> 1.2.3.4:443\n' | bin/wazuh-logtest 2>&1 | grep -E 'id:|level:|description:|ids\.' 
C="curl -sk --cert /etc/wazuh-indexer/certs/admin.pem --key /etc/wazuh-indexer/certs/admin-key.pem -H Content-Type:application/json https://127.0.0.1:9200"
$C/_plugins/_ism/policies/lab-60-jours -X PUT -d '{"policy":{"description":"Suppression apres 60 jours","default_state":"actif","states":[{"name":"actif","actions":[],"transitions":[{"state_name":"supprimer","conditions":{"min_index_age":"60d"}}]},{"name":"supprimer","actions":[{"delete":{}}],"transitions":[]}],"ism_template":[{"index_patterns":["wazuh-alerts-*","wazuh-monitoring-*","wazuh-statistics-*"],"priority":100}]}}' | cut -c1-160; echo
$C/_plugins/_ism/add/wazuh-alerts-*,wazuh-monitoring-*,wazuh-statistics-* -X POST -d '{"policy_id":"lab-60-jours"}' | cut -c1-160; echo
bin/agent_groups -l; ss -lunp | grep ':514 '
S
