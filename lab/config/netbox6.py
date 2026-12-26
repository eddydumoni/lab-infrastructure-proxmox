# Nouveaux services et memoire des machines
from virtualization.models import VirtualMachine
from ipam.models import Service
for n,m,sv in [('ADMIN01',640,[('step-ca','9443'),('CrowdSec','8070')]),('BASTION01',1024,[('Oxidized','8888')]),('SUPERVISION01',3328,[]),('DEVOPS01',4096,[]),('WAZUH01',2688,[])]:
    v=VirtualMachine.objects.get(name=n); v.snapshot(); v.memory=m; v.full_clean(); v.save()
    for a,b in sv:
        if not Service.objects.filter(name=a).exists():
            o=Service(name=a,port_mappings=['tcp/'+b]); o.parent=v; o.full_clean(); o.save(); o.ipaddresses.set([v.primary_ip4])
print('NETBOX',Service.objects.count(),'services', sum(x.memory or 0 for x in VirtualMachine.objects.all()),'Mo')
