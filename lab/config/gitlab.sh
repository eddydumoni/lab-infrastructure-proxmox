cd /root/lab; python3 - <<'P'
import os,json,base64
o={}
for r,d,f in os.walk('.'):
    d[:]=[x for x in d if x not in ('__pycache__','.git')]
    for n in f:
        p=os.path.join(r,n)[2:]
        if n.endswith(('.log','.pyc','.tar','.gz')) or os.path.getsize(p)>600000: continue
        o[p]=base64.b64encode(open(p,'rb').read()).decode()
json.dump(o,open('/tmp/depot.json','w')); print(len(o),'fichiers')
P
scp -q /tmp/depot.json config/gitlab.rb root@192.0.2.30:/tmp/; rm /tmp/depot.json; ssh -n root@192.0.2.30 'chmod 644 /tmp/depot.json /tmp/gitlab.rb; gitlab-rails runner /tmp/gitlab.rb 2>&1 | tail -30; rm /tmp/depot.json'
