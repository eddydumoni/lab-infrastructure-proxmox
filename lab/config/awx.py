import json, os
from awx.main.models import *
s = json.load(open('/tmp/awx-s.json')); os.remove('/tmp/awx-s.json')
org, _ = Organization.objects.get_or_create(name='Lab', defaults={'description': 'Infrastructure du lab'})
def cred(nom, genre, inputs):
    t = CredentialType.objects.get(namespace=genre)
    c = Credential.objects.filter(name=nom).first() or Credential(name=nom, credential_type=t, organization=org)
    c.inputs = {}
    c.save()
    c.inputs = inputs
    c.save()
    return c
ssh = cred('SSH - awx-ansible', 'ssh', {'username': 'awx-ansible', 'ssh_key_data': s['cle'], 'become_method': 'sudo'})
git = cred('GitLab - lecture seule', 'scm', {'username': s['git_user'], 'password': s['git_jeton']})
inv, _ = Inventory.objects.get_or_create(name='Serveurs du lab', organization=org)
inv.variables = 'ansible_python_interpreter: /usr/bin/python3\nansible_timeout: 90'; inv.save()
M = {'admin01': '192.0.2.5', 'bastion01': '192.0.2.15', 'supervision01': '192.0.2.20', 'wazuh01': '192.0.2.21', 'graylog01': '192.0.2.22', 'devops01': '192.0.2.30', 'k3s01': '192.0.2.40'}
G = {'administration': ['admin01', 'bastion01'], 'supervision': ['supervision01', 'wazuh01', 'graylog01'], 'devops': ['devops01', 'k3s01']}
for h, ip in M.items():
    Host.objects.update_or_create(name=h, inventory=inv, defaults={'variables': 'ansible_host: ' + ip})
for g, l in G.items():
    x, _ = Group.objects.get_or_create(name=g, inventory=inv)
    x.hosts.set(Host.objects.filter(inventory=inv, name__in=l))
p = Project.objects.filter(name='Infrastructure (GitLab)').first() or Project(name='Infrastructure (GitLab)', organization=org)
p.scm_type = 'git'; p.scm_url = 'http://192.0.2.30/lab/infrastructure.git'; p.scm_branch = 'main'; p.credential = git; p.scm_update_on_launch = True; p.scm_update_cache_timeout = 300
p.save()
J = [('Etat du parc', 'etat', 'Mises a jour en attente, disque, services en echec', 'DTSTART;TZID=Europe/Paris:20261227T070000 RRULE:FREQ=DAILY;INTERVAL=1'),
     ('Controle de conformite', 'conformite', 'SSH, pare-feu, journaux, absence de DHCP', 'DTSTART;TZID=Europe/Paris:20261227T072000 RRULE:FREQ=DAILY;INTERVAL=1'),
     ('Mises a jour des paquets', 'mises-a-jour', 'Lancement manuel, une machine a la fois', None)]
nt, _ = NotificationTemplate.objects.get_or_create(name='ntfy', organization=org, defaults=dict(notification_type='webhook', notification_configuration={'url': 'http://192.0.2.20:8090/', 'http_method': 'POST', 'headers': {}, 'username': '', 'password': '', 'disable_ssl_verification': False}))
for nom, f, d, r in J:
    t = JobTemplate.objects.filter(name=nom).first() or JobTemplate(name=nom)
    t.description = d; t.organization = org; t.job_type = 'run'; t.inventory = inv; t.project = p; t.playbook = 'ansible/awx/%s.yml' % f
    t.forks = 2; t.timeout = 1800; t.ask_limit_on_launch = True; t.save()
    t.credentials.set([ssh])
    if r and not Schedule.objects.filter(name=nom + ' - quotidien').exists():
        Schedule.objects.create(name=nom + ' - quotidien', unified_job_template=t, rrule=r, enabled=True)
for o in ('Demo Job Template',): JobTemplate.objects.filter(name=o).delete()
for o in ('Demo Project',): Project.objects.filter(name=o).delete()
Inventory.objects.filter(name='Demo Inventory').delete(); Credential.objects.filter(name='Demo Credential').delete()
print('AWX', Host.objects.count(), 'hotes', JobTemplate.objects.count(), 'modeles', [str(x.next_run) for x in Schedule.objects.filter(name__contains='quotidien')])
if not p.last_job_run: p.update()
for e in ExecutionEnvironment.objects.all():
    e.pull = 'missing'; e.save()
InstanceGroup.objects.filter(is_container_group=True).update(max_concurrent_jobs=1)
