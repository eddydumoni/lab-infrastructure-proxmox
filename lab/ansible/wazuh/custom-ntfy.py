import json,sys,urllib.request
a=json.load(open(sys.argv[1])); r=a['rule']; n=int(r['level'])
d={'topic':'lab-securite','title':'Wazuh niveau %d - %s'%(n,a.get('agent',{}).get('name','?')),'message':r['description']+'\nRegle '+r['id']+' - '+a.get('timestamp',''),'priority':5 if n>=12 else 4,'tags':['shield']}
urllib.request.urlopen(urllib.request.Request(sys.argv[3],json.dumps(d).encode(),{'Content-Type':'application/json'}),timeout=10)
