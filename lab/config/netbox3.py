# Hyperviseur, champs personnalises, disques, filtres, modeles d'export et journal
from django.contrib.contenttypes.models import ContentType
from django.utils.text import slugify
from dcim.models import *
from virtualization.models import *
from extras.models import *
from core.models import ObjectType
from users.models import User
S = Site.objects.first(); C = Cluster.objects.first(); u = User.objects.get(username='admin')
vt = ObjectType.objects.get_for_model(VirtualMachine)
m, _ = Manufacturer.objects.get_or_create(name='Proxmox', defaults={'slug': 'proxmox'})
t, _ = DeviceType.objects.get_or_create(model='Noeud Proxmox VE', manufacturer=m, defaults={'slug': 'noeud-proxmox-ve', 'u_height': 1})
r, _ = DeviceRole.objects.get_or_create(name='Hyperviseur', defaults={'slug': 'hyperviseur', 'color': '9c27b0'})
h, _ = Device.objects.get_or_create(name='pve', site=S, defaults={'device_type': t, 'role': r, 'status': 'active', 'comments': "Hyperviseur partage"})
if h.cluster_id != C.id:
    h.cluster = C; h.save()
F = [('vmid', 'integer', 'VMID Proxmox', 'Numero de la machine dans Proxmox'), ('demarrage_auto', 'boolean', 'Demarrage automatique', 'La machine repart avec le Proxmox'), ('sauvegardee', 'boolean', 'Sauvegardee chaque nuit', 'Incluse dans lab-sauvegarde'), ('par_bastion', 'boolean', 'Accessible par le bastion', 'Connexion disponible dans Guacamole'), ('acces_web', 'url', 'Acces web', 'Adresse principale depuis le navigateur')]
for n, ty, la, de in F:
    f, _ = CustomField.objects.get_or_create(name=n, defaults={'type': ty, 'label': la, 'description': de, 'group_name': 'Exploitation'})
    f.object_types.add(vt)
B = 'http://198.51.100.50'
V = {'ADMIN01': (111, 1, 1, 1, B, 16), 'FW-OPNSENSE': (112, 1, 1, 0, 'https://198.51.100.50:8446', 20), 'KALI01': (114, 0, 0, 1, None, 30), 'SRV-AD01': (115, 1, 0, 1, None, 40), 'SUPERVISION01': (116, 1, 1, 1, B + ':3000', 40), 'WAZUH01': (117, 1, 1, 1, 'https://198.51.100.50:8443', 40), 'GRAYLOG01': (118, 1, 1, 1, B + ':9000', 30), 'DEVOPS01': (119, 1, 1, 1, B + ':8082', 40), 'K3S01': (120, 1, 1, 1, B + ':30080', 40), 'BASTION01': (121, 1, 1, 1, 'https://198.51.100.50:8444', 16)}
for n, (i, a, s, b, w, g) in V.items():
    v = VirtualMachine.objects.get(name__iexact=n); v.device = h; v.start_on_boot = 'on' if a else 'off'
    v.custom_field_data.update({'vmid': i, 'demarrage_auto': bool(a), 'sauvegardee': bool(s), 'par_bastion': bool(b), 'acces_web': w})
    if not v.virtualdisks.exists():
        v.disk = None; v.save(); VirtualDisk.objects.create(virtual_machine=v, name='disque-principal', size=g * 1024)
    else: v.save()
for n, p in [('Machines non sauvegardees', {'cf_sauvegardee': ['false']}), ('Sans demarrage automatique', {'cf_demarrage_auto': ['false']})]:
    f, _ = SavedFilter.objects.get_or_create(slug=slugify(n), defaults={'name': n, 'parameters': p, 'shared': True, 'enabled': True}); f.object_types.add(vt)
X = [('Inventaire Ansible', 'text/plain', 'yml', "all:\n  hosts:\n{% for v in queryset %}{% if v.primary_ip4 %}    {{ v.name|lower }}: {ansible_host: {{ v.primary_ip4.address.ip }}}\n{% endif %}{% endfor %}"), ('Fiche des machines (CSV)', 'text/csv', 'csv', "nom;vmid;adresse;processeurs;memoire_mo;disque_mo;sauvegardee\n{% for v in queryset %}{{ v.name }};{{ v.cf.vmid }};{{ v.primary_ip4.address.ip if v.primary_ip4 }};{{ v.vcpus }};{{ v.memory }};{{ v.disk }};{{ v.cf.sauvegardee }}\n{% endfor %}")]
for n, mi, e, c in X:
    x, _ = ExportTemplate.objects.get_or_create(name=n, defaults={'template_code': c, 'mime_type': mi, 'file_extension': e, 'as_attachment': True}); x.object_types.add(vt)
fw = VirtualMachine.objects.get(name__iexact='FW-OPNSENSE')
if not JournalEntry.objects.filter(assigned_object_id=fw.id).exists():
    JournalEntry.objects.create(assigned_object=fw, created_by=u, kind='warning', comments="Aucun serveur DHCP ne doit fonctionner sur cette machine. Verifier apres chaque mise a jour.")
print('machines', VirtualMachine.objects.count(), 'disques', VirtualDisk.objects.count(), 'champs', CustomField.objects.count(), 'exports', ExportTemplate.objects.count())
