from dcim.models import *
from ipam.models import *
from virtualization.models import *
s,_=Site.objects.get_or_create(name='Site principal',slug='site-principal')
t,_=ClusterType.objects.get_or_create(name='Proxmox VE',slug='proxmox-ve')
c,_=Cluster.objects.get_or_create(name='pve / Lab',type=t)
Prefix.objects.get_or_create(prefix='192.0.2.0/24',defaults={'description':'Reseau interne du lab'})
Prefix.objects.get_or_create(prefix='198.51.100.0/24',defaults={'description':'Reseau externe'})
IPAddress.objects.get_or_create(address='198.51.100.50/24',defaults={'dns_name':'admin01.lab.example','description':'ADMIN01 cote externe'})
IPAddress.objects.get_or_create(address='198.51.100.254/24',defaults={'description':'Reserve au WAN OPNsense'})
for n,ip,ram,d,desc in [('BASTION01',15,1024,16,'Bastion Guacamole'),('FW-OPNSENSE',1,2048,20,'Pare-feu, Suricata'),('ADMIN01',5,512,16,'Ansible, DNS, sauvegardes'),('SRV-AD01',10,2560,40,'Windows Server 2022'),('SUPERVISION01',20,3072,40,'Zabbix, Grafana, LibreNMS, NetBox, Prometheus, RADIUS, TACACS+'),('WAZUH01',21,3072,40,'SIEM Wazuh'),('GRAYLOG01',22,3072,30,'Journaux'),('DEVOPS01',30,4096,40,'GitLab, Jenkins'),('K3S01',40,4096,40,'Kubernetes, AWX'),('KALI01',50,1024,30,'Poste Kali, usage defensif')]:
    v,_=VirtualMachine.objects.get_or_create(name=n,cluster=c); v.memory=ram; v.disk=d*1000; v.vcpus=2; v.description=desc[:200]; v.save()
    i,_=VMInterface.objects.get_or_create(virtual_machine=v,name='lan')
    a,_=IPAddress.objects.get_or_create(address='192.0.2.%d/24'%ip); a.dns_name=n.lower()+'.lab.example'; a.assigned_object=i; a.save(); v.primary_ip4=a; v.save()
print('NETBOX',VirtualMachine.objects.count(),'VM',IPAddress.objects.count(),'IP')
