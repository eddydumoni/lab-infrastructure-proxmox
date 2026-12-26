# Verifie que guacd (bastion) negocie SSH avec chaque serveur. Compte inexistant : seule la negociation est testee.
import socket,subprocess,time
ip=subprocess.check_output("docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' bastion-guacd-1",shell=True,text=True).strip()
m=lambda *a: (','.join(f'{len(x)}.{x}' for x in a)+';').encode()
for h in ('5','15','20','21','22','30','40'):
    s=socket.create_connection((ip,4822),10); s.settimeout(12); s.sendall(m('select','ssh')); b=b''
    while b';' not in b: b+=s.recv(8192)
    n=[x.split('.',1)[1] for x in b.decode().split(';')[0].split(',')][1:]
    v={'VERSION_1_5_0':'VERSION_1_5_0','hostname':'192.0.2.'+h,'port':'22','username':'test-bastion','password':'x'}
    s.sendall(m('size','800','600','96')+m('audio')+m('video')+m('image')+m('connect',*[v.get(a,'') for a in n])); time.sleep(4); r=b''
    try:
        while b'error' not in r and len(r)<200000:
            d=s.recv(8192)
            if not d: break
            r+=d
    except Exception: pass
    s.close(); i=r.find(b'5.error'); print('192.0.2.'+h, r[i:i+90].decode(errors='replace') if i>=0 else 'pas de reponse')
