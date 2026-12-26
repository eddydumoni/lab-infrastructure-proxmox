"""Lance un modele AWX, attend la fin et affiche le resultat. Usage : deployer.py MODELE COMMIT"""
import json, os, sys, time, urllib.parse, urllib.request
A = 'http://192.0.2.40:30080'
def api(chemin, donnees=None, brut=False):
    q = urllib.request.Request(A + chemin, headers={'Authorization': 'Bearer ' + os.environ['AWX_JETON'], 'Content-Type': 'application/json'}, data=None if donnees is None else json.dumps(donnees).encode())
    r = urllib.request.urlopen(q, timeout=90).read()
    return r.decode() if brut else json.loads(r)
m = api('/api/v2/job_templates/?name=' + urllib.parse.quote(sys.argv[1]))['results'][0]['id']
j = api('/api/v2/job_templates/%d/launch/' % m, {'extra_vars': {'commit': sys.argv[2]}})['id']
print('Tache AWX', j, 'lancee', flush=True)
for _ in range(120):
    e = api('/api/v2/jobs/%d/' % j)
    if e['finished']:
        break
    time.sleep(10)
print(api('/api/v2/jobs/%d/stdout/?format=txt' % j, brut=True)[-3000:])
print('Resultat :', e['status'])
sys.exit(e['status'] != 'successful')
