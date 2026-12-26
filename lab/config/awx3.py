from awx.main.models import *
inv = Inventory.objects.get(name='Parc (NetBox)')
for t in JobTemplate.objects.filter(name__in=('Etat du parc', 'Controle de conformite', 'Mises a jour des paquets')): t.inventory = inv; t.save(); print('tache', t.name, '->', t.inventory.name)
print('tache hotes NetBox', sorted(inv.hosts.values_list('name', flat=True)))
print('tache groupes', sorted(inv.groups.values_list('name', flat=True)))
