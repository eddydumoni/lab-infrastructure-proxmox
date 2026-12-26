#!/usr/bin/env python3
"""Inventaire Ansible lu dans NetBox : machines Debian actives, groupees par role et par etiquette."""
import json, os, urllib.request
j = os.environ.get('NETBOX_JETON') or open('/root/.netbox-jeton').read().strip()
u = os.environ.get('NETBOX_URL', 'http://192.0.2.20:8001')
q = urllib.request.Request(u + '/api/virtualization/virtual-machines/?status=active&limit=200',
                           headers={'Authorization': ('Bearer ' if j.startswith('nbt_') else 'Token ') + j, 'Accept': 'application/json'})
r = {'_meta': {'hostvars': {}}, 'all': {'vars': {'ansible_python_interpreter': '/usr/bin/python3', 'ansible_timeout': 90}}}
for v in json.load(urllib.request.urlopen(q, timeout=60))['results']:
    if not (v['platform'] and v['platform']['name'].startswith('Debian') and v['primary_ip4']):
        continue
    n = v['name'].lower()
    r['_meta']['hostvars'][n] = {'ansible_host': v['primary_ip4']['address'].split('/')[0], 'vmid': v['custom_fields'].get('vmid'), 'memoire_mo': v['memory']}
    for g in [v['role']['slug']] + ['etiquette_' + t['slug'] for t in v['tags']]:
        r.setdefault(g.replace('-', '_'), {'hosts': []})['hosts'].append(n)
print(json.dumps(r, indent=1))
