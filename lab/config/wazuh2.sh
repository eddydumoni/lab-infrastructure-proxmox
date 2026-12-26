set -e; cd /root/lab/ansible; H=root@192.0.2.21
ansible -i hosts.yml supervision01,graylog01,devops01,bastion01 -f 2 -m apt -a 'name=python3-docker state=present' | grep -cE 'SUCCESS|CHANGED'
ssh -n $H '/var/ossec/bin/agent_groups -a -g docker -q >/dev/null 2>&1 || true'
scp -q wazuh/docker.conf $H:/var/ossec/etc/shared/docker/agent.conf; scp -q wazuh/lab_docker.xml $H:/var/ossec/etc/rules/
ssh $H bash <<'S'
cd /var/ossec; chown wazuh:wazuh etc/shared/docker/agent.conf etc/rules/lab_docker.xml; chmod 660 etc/shared/docker/agent.conf etc/rules/lab_docker.xml
id(){ bin/manage_agents -l | sed -n "s/.*ID: \([0-9]*\), Name: $1,.*/\1/Ip"; }
for n in supervision01 graylog01 devops01 bastion01; do bin/agent_groups -a -i $(id $n) -g docker -q; done
bin/verify-agent-conf | grep -ci ok; bin/wazuh-analysisd -t 2>&1 | grep -iE 'error|warn' | head -4; systemctl restart wazuh-manager; systemctl is-active wazuh-manager
python3 - <<'P'
import sqlite3,glob
N={'000':'WAZUH01','001':'ADMIN01','002':'SUPERVISION01','003':'GRAYLOG01','004':'DEVOPS01','005':'K3S01','006':'SRV-AD01','007':'BASTION01'}
for f in sorted(glob.glob('/var/ossec/queue/db/0*.db')):
    try:
        for r in sqlite3.connect('file:%s?mode=ro'%f,uri=True).execute('select policy_id,pass,fail,invalid,score from sca_scan_info'): print('%-14s %-32s reussis %3d  echecs %3d  score %d %%'%(N.get(f[-6:-3],f[-6:-3]),r[0],r[1],r[2],r[4]))
    except Exception as e: print(f,e)
P
S
