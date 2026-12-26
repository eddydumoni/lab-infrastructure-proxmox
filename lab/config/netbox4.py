from virtualization.models import VirtualMachine as V
for n,m in (('SUPERVISION01',3328),('BASTION01',768),('WAZUH01',2816),('DEVOPS01',4352)):
    v=V.objects.get(name__iexact=n); v.snapshot(); v.memory=m; v.save()
print('RAM totale', sum(v.memory for v in V.objects.all()))
