import hashlib,os,subprocess,uuid
E={l.split('=',1)[0]:l.strip().split('=',1)[1] for l in open('/root/secrets.env') if '=' in l}
pw=os.environ.get('NP') or E['GUAC_ADMIN']; k=open('/root/.ssh/bastion').read()
q=lambda s:"'"+str(s).replace("'","''")+"'"
salt=os.urandom(32).hex().upper(); h=hashlib.sha256((pw+salt).encode()).hexdigest().upper()
sql="BEGIN; UPDATE guacamole_user SET password_hash=decode('%s','hex'),password_salt=decode('%s','hex'),password_date=now() WHERE entity_id=(SELECT entity_id FROM guacamole_entity WHERE name IN ('guacadmin','admin') AND type='USER' LIMIT 1); UPDATE guacamole_entity SET name='admin' WHERE name='guacadmin' AND type='USER';"%(h,salt)
L=[('Serveurs Linux','ADMIN01',5),('Serveurs Linux','SUPERVISION01',20),('Serveurs Linux','WAZUH01',21),('Serveurs Linux','GRAYLOG01',22),('Serveurs Linux','DEVOPS01',30),('Serveurs Linux','K3S01',40),('Postes','KALI01',50)]
rec={'recording-path':'/var/lib/guacamole/recordings/${HISTORY_UUID}','recording-name':'session','create-recording-path':'true'}
for g in ('Serveurs Linux','Windows','Postes'): sql+="INSERT INTO guacamole_connection_group(connection_group_name,type) SELECT %s,'ORGANIZATIONAL' WHERE NOT EXISTS(SELECT 1 FROM guacamole_connection_group WHERE connection_group_name=%s);"%(q(g),q(g))
def c(g,n,pr,P):
    s="DELETE FROM guacamole_connection WHERE connection_name=%s; INSERT INTO guacamole_connection(connection_name,parent_id,protocol,max_connections) VALUES(%s,(SELECT connection_group_id FROM guacamole_connection_group WHERE connection_group_name=%s),%s,3);"%(q(n),q(n),q(g),q(pr))
    for a,b in {**P,**rec}.items(): s+="INSERT INTO guacamole_connection_parameter SELECT connection_id,%s,%s FROM guacamole_connection WHERE connection_name=%s;"%(q(a),q(b),q(n))
    return s
for g,n,i in L: sql+=c(g,n,'ssh',{'hostname':'192.0.2.%d'%i,'port':'22','username':'exploitation','private-key':k,'font-size':'11','color-scheme':'gray-black'})
sql+=c('Windows','SRV-AD01','rdp',{'hostname':'192.0.2.10','port':'3389','security':'nla','ignore-cert':'true','domain':'LAB','server-layout':'fr-fr-azerty','resize-method':'display-update'})
sql+="COMMIT;"
r=subprocess.run(['docker','exec','-i','bastion-db-1','psql','-q','-v','ON_ERROR_STOP=1','-U','guacamole','-d','guacamole'],input=sql,text=True,capture_output=True); print('BASTION','OK' if r.returncode==0 else 'ECHEC '+r.stderr[:200]); raise SystemExit(r.returncode)
