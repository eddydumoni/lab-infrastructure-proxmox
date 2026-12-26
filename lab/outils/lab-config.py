import base64,json,os,time,urllib.request as U
P=os.environ['NP']
def call(u,d=None,h={}):
    r=U.Request(u,json.dumps(d).encode() if d is not None else None,{'Content-Type':'application/json',**h}); b=U.urlopen(r,timeout=20).read(); return json.loads(b) if b else {}
try:
    g='http://192.0.2.22:9000/api/'; h={'Authorization':'Basic '+base64.b64encode(('admin:'+P).encode()).decode(),'X-Requested-By':'lab','Accept':'application/json'}
    for _ in range(40):
        try: I=call(g+'system/inputs',h=h); break
        except Exception as e: err=e; time.sleep(6)
    else: raise err
    if not any(i['title']=='Syslog lab' for i in I['inputs']): call(g+'system/inputs',{'title':'Syslog lab','global':True,'type':'org.graylog2.inputs.syslog.udp.SyslogUDPInput','configuration':{'bind_address':'0.0.0.0','port':1514,'recv_buffer_size':262144,'number_worker_threads':2,'store_full_message':False,'force_rdns':False,'allow_override_date':True,'expand_structured_data':False}},h)
    print('Graylog : reception des journaux active')
except Exception as e: print('Graylog : ECHEC configuration',type(e).__name__,getattr(e,'code',''))
try:
    z='http://192.0.2.20:8080/api_jsonrpc.php'; T={}
    def a(m,p):
        r=call(z,{'jsonrpc':'2.0','method':m,'params':p,'id':1},T)
        if 'error' in r: raise RuntimeError(r['error']['data'])
        return r['result']
    T={'Authorization':'Bearer '+a('user.login',{'username':'Admin','password':P})}
    q=a('hostgroup.get',{'filter':{'name':['Lab']}}); gid=q[0]['groupid'] if q else a('hostgroup.create',{'name':'Lab'})['groupids'][0]
    tid=a('template.get',{'filter':{'host':['Linux by SNMP']}})[0]['templateid']; ex={x['host'] for x in a('host.get',{'output':['host']})}
    for n,i in [('ADMIN01',5),('SUPERVISION01',20),('WAZUH01',21),('GRAYLOG01',22),('DEVOPS01',30),('K3S01',40),('BASTION01',15),('FW-OPNSENSE',1)]:
        if n not in ex: a('host.create',{'host':n,'groups':[{'groupid':gid}],'templates':[{'templateid':tid}],'macros':[{'macro':'{$SNMP_COMMUNITY}','value':os.environ['SNMPC'],'type':1}],'interfaces':[{'type':2,'main':1,'useip':1,'ip':'192.0.2.%d'%i,'dns':'','port':'161','details':{'version':2,'bulk':1,'community':'{$SNMP_COMMUNITY}'}}]})
    print('Zabbix : serveurs ajoutes')
except Exception as e: print('Zabbix : ECHEC configuration',type(e).__name__,str(e)[:120])
