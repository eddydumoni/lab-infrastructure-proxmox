from netaddr import IPNetwork
from dcim.models import *
from ipam.models import *
from virtualization.models import *
from tenancy.models import *
from extras.models import *
from core.models import ObjectType
from django.utils import timezone
def g(M,k,**d):
    o=M.objects.filter(**k).first() or M(**k)
    for a,b in d.items(): setattr(o,a,b)
    o.full_clean(); o.save(); return o
from django.utils.text import slugify
sl=lambda s: slugify(s.replace(".","-"))
T={n:g(Tag,dict(slug=sl(n)),name=n,color=c,description=d) for n,c,d in [('Production','4caf50','Service en exploitation'),('S\u00e9curit\u00e9','f44336','Pare-feu, SIEM, bastion'),('Supervision','2196f3','M\u00e9triques, journaux, alertes'),('DevOps','9c27b0','Forge, CI, orchestration'),('Annuaire','ff9800','Identit\u00e9s et DNS'),('Test','9e9e9e','Poste de test'),('Sauvegard\u00e9','009688','Inclus dans la sauvegarde de 3 h 17')]}
te=g(Tenant,dict(slug='lab'),name='Lab',description='Lab personnel')
cg=g(ContactRole,dict(slug='administrateur'),name='Administrateur')
co=g(Contact,dict(name='Administrateur'),title='Administrateur du lab')
if not ContactAssignment.objects.filter(contact=co).exists(): ContactAssignment(contact=co,role=cg,object=te,priority='primary').save()
rg=g(Region,dict(slug='auvergne-rhone-alpes'),name='Auvergne-Rh\u00f4ne-Alpes')
s=g(Site,dict(slug='site-principal'),name='Site principal',region=rg,status='active',time_zone='Europe/Paris',description='Hyperviseur Proxmox')
c=Cluster.objects.first(); c.scope=s; c.tenant=te; c.status='active'; c.description='Proxmox VE 9.2, n\u0153ud partag\u00e9'; c.save()
ct,_=CustomField.objects.get_or_create(name='vmid',defaults=dict(label='ID Proxmox',type='integer',group_name='Proxmox',description='Num\u00e9ro de la machine dans Proxmox'))
ce,_=CustomField.objects.get_or_create(name='type_proxmox',defaults=dict(label='Type',type='text',group_name='Proxmox'))
ot=ObjectType.objects.get_for_model(VirtualMachine); ct.object_types.set([ot]); ce.object_types.set([ot])
vr=g(VRF,dict(name='LAB'),description='R\u00e9seau priv\u00e9 du lab',tenant=te,enforce_unique=True)
ri=g(RIR,dict(slug='rfc1918'),name='RFC 1918',is_private=True)
g(Aggregate,dict(prefix='192.168.0.0/16'),rir=ri,tenant=te,description='Adressage priv\u00e9 du lab')
g(Aggregate,dict(prefix='10.0.0.0/8'),rir=ri,description='Adressage priv\u00e9')
rp={n:g(Role,dict(slug=sl(n)),name=n,weight=w) for n,w in (('Serveurs',100),('Transit externe',200))}
for px,d,ro,t in (('198.51.100.0/24','R\u00e9seau externe, passerelle 198.51.100.1','Transit externe',None),('198.51.100.0/24','Plage attribu\u00e9e au lab','Transit externe',te),('192.0.2.0/24','R\u00e9seau priv\u00e9 du lab (LAB-PRIVE)','Serveurs',te)):
    o=Prefix.objects.filter(prefix=px).first() or Prefix(prefix=px); o.description=d; o.role=rp[ro]; o.tenant=t; o.scope=s; o.status='container' if px.endswith('/15') else 'active'; o.save()
for a,b,d in (('192.0.2.1/24','192.0.2.9/24','Infrastructure r\u00e9seau'),('192.0.2.10/24','192.0.2.19/24','Annuaire et acc\u00e8s'),('192.0.2.20/24','192.0.2.29/24','Supervision et s\u00e9curit\u00e9'),('192.0.2.30/24','192.0.2.49/24','DevOps et conteneurs'),('192.0.2.50/24','192.0.2.59/24','Postes de test')):
    if not IPRange.objects.filter(start_address=a).exists(): IPRange(start_address=IPNetwork(a),end_address=IPNetwork(b),status='reserved',description=d,tenant=te).save()
PF={n:g(Platform,dict(slug=sl(n)),name=n) for n in ('Debian 13','Windows Server 2022','OPNsense 26.7','Kali Linux')}
RO={n:g(DeviceRole,dict(slug=sl(n)),name=n,color=k,vm_role=True) for n,k in (('Administration','607d8b'),('Pare-feu','f44336'),('Contr\u00f4leur de domaine','ff9800'),('Supervision','2196f3'),('S\u00e9curit\u00e9','e91e63'),('DevOps','9c27b0'),('Bastion','ff5722'),('Poste de test','9e9e9e'))}
M=[('ADMIN01',111,'Conteneur','Debian 13','Administration',2,'Production Sauvegard\u00e9',[('Portail','80'),('DNS','53'),('SSH','22')]),
('FW-OPNSENSE',112,'VM','OPNsense 26.7','Pare-feu',2,'Production S\u00e9curit\u00e9 Sauvegard\u00e9',[('Interface web','443'),('DNS','53'),('SSH','22')]),
('KALI01',114,'VM','Kali Linux','Poste de test',2,'Test',[('SSH','22')]),
('SRV-AD01',115,'VM','Windows Server 2022','Contr\u00f4leur de domaine',2,'Production Annuaire',[('LDAP','389'),('Kerberos','88'),('DNS','53'),('Bureau \u00e0 distance','3389')]),
('SUPERVISION01',116,'Conteneur','Debian 13','Supervision',4,'Production Supervision Sauvegard\u00e9',[('Zabbix','8080'),('Grafana','3000'),('LibreNMS','8000'),('NetBox','8001'),('Uptime Kuma','3001'),('Prometheus','9090'),('Alertmanager','9093'),('ntfy','8090'),('TACACS+','49')]),
('WAZUH01',117,'Conteneur','Debian 13','S\u00e9curit\u00e9',4,'Production S\u00e9curit\u00e9 Sauvegard\u00e9',[('Wazuh','443'),('Agents Wazuh','1514,1515')]),
('GRAYLOG01',118,'Conteneur','Debian 13','Supervision',4,'Production Supervision Sauvegard\u00e9',[('Graylog','9000')]),
('DEVOPS01',119,'Conteneur','Debian 13','DevOps',4,'Production DevOps Sauvegard\u00e9',[('GitLab','80'),('Jenkins','8081')]),
('K3S01',120,'VM','Debian 13','DevOps',4,'Production DevOps Sauvegard\u00e9',[('AWX','30080'),('API Kubernetes','6443')]),
('BASTION01',121,'Conteneur','Debian 13','Bastion',2,'Production S\u00e9curit\u00e9 Sauvegard\u00e9',[('Guacamole','8080')])]
for n,i,ty,p,r,_,tg,sv in M:
    v=VirtualMachine.objects.get(name=n); v.snapshot(); v.role=RO[r]; v.platform=PF[p]; v.tenant=te; v.site=s; v.status='active'; v.custom_field_data.update(vmid=i,type_proxmox=ty); v.save(); v.tags.set([T[x] for x in tg.split()])
    ip=v.primary_ip4; ip.tenant=te; ip.status='active'; ip.save()
    for a,b in sv:
        o=Service.objects.filter(name=a,virtual_machine=v).first() if hasattr(Service,'virtual_machine') else Service.objects.filter(name=a,parent_object_id=v.pk).first()
        if not o:
            o=Service(name=a,port_mappings=['tcp/'+x for x in b.split(',')]); o.parent=v; o.full_clean(); o.save(); o.ipaddresses.set([ip])
for n,a in (('ADMIN01','198.51.100.50/24'),('FW-OPNSENSE','198.51.100.254/24')):
    v=VirtualMachine.objects.get(name=n); w,_=VMInterface.objects.get_or_create(virtual_machine=v,name='wan'); o=IPAddress.objects.get(address=a); o.assigned_object=w; o.tenant=te; o.dns_name=n.lower()+'.lab.example'; o.description='C\u00f4t\u00e9 \u00e9cole'; o.save()
if not ConfigContext.objects.filter(name='Base du lab').exists():
    x=ConfigContext(name='Base du lab',weight=1000,data={'dns':['192.0.2.5'],'domaine':'lab.example','ntp':['0.fr.pool.ntp.org'],'passerelle':'192.0.2.1','syslog':'192.0.2.22:1514','snmp_collecteur':'192.0.2.20'}); x.save(); x.sites.set([s])
if not JournalEntry.objects.exists():
    JournalEntry(assigned_object=c,kind='info',comments='Mise en service du lab. 24 Go de RAM attribu\u00e9s sur 24 autoris\u00e9s.').save()
print('NETBOX',VirtualMachine.objects.count(),'VM',Service.objects.count(),'services',Prefix.objects.count(),'prefixes',Tag.objects.count(),'tags')
