<?php
require_once('/usr/local/opnsense/mvc/script/load_phalcon.php');
use OPNsense\Core\Config;
function fin($m,$n){ $e=0; foreach($m->performValidation() as $x){ echo "$n : ".$x->getField().' '.$x->getMessage()."\n"; $e++; } if(!$e){ $m->serializeToConfig(); echo "$n OK\n"; } return $e; }
function mets($n,$a){ foreach($a as $k=>$v){ if(!isset($n->$k)){ echo "champ absent $k\n"; continue; } $n->$k=(string)$v; } }
$c=Config::getInstance()->object();
function leg($n,$k,$v){ if(isset($n->$k)) $n->$k=$v; else $n->addChild($k,$v); }
leg($c->system,'timeservers','0.fr.pool.ntp.org 1.fr.pool.ntp.org'); leg($c->system->webgui,'noantilockout','1'); leg($c->system->webgui,'althostnames','198.51.100.50 fw.lab.example opnsense.lab.example'); leg($c->system->webgui,'disablehttpredirect','1');
leg($c->interfaces->wan,'gateway','WAN_GW'); leg($c->interfaces->wan,'descr','WAN'); leg($c->interfaces->lan,'descr','LAN_LAB');
unset($c->trigger_initial_wizard);
$g=new OPNsense\Routing\Gateways(); foreach($g->gateway_item->iterateItems() as $u=>$x) $g->gateway_item->del($u);
mets($g->gateway_item->Add(),['name'=>'WAN_GW','descr'=>'Passerelle externe','interface'=>'wan','ipprotocol'=>'inet','gateway'=>'198.51.100.1','defaultgw'=>1,'monitor_disable'=>1]); fin($g,'passerelle');
$a=new OPNsense\Firewall\Alias(); $L=[['LAB_ADMIN','host',"192.0.2.5\n192.0.2.15",'ADMIN01 et bastion'],['RESEAUX_PRIVES','network',"10.0.0.0/8\n172.16.0.0/12\n192.168.0.0/16\n169.254.0.0/16",'Reseaux internes, dont le reseau externe'],['PORTS_ADMIN','port',"22\n80\n443",'Administration du pare-feu'],['PORTS_WEB','port',"80\n443",'Navigation et mises a jour']];
foreach($L as $l){ foreach($a->aliases->alias->iterateItems() as $u=>$x) if((string)$x->name==$l[0]) $a->aliases->alias->del($u); mets($a->aliases->alias->Add(),['enabled'=>1,'name'=>$l[0],'type'=>$l[1],'content'=>$l[2],'description'=>$l[3]]); } if(fin($a,'alias')) exit(1); Config::getInstance()->save();
$f=new OPNsense\Firewall\Filter(); foreach($f->rules->rule->iterateItems() as $u=>$x) $f->rules->rule->del($u);
$R=[['pass','TCP','LAB_ADMIN','(self)','PORTS_ADMIN',0,'Administration depuis ADMIN01 et le bastion'],['block','TCP','lan','(self)','PORTS_ADMIN',1,'Administration interdite aux autres machines'],['pass','TCP/UDP','lan','lanip','53',0,'DNS du pare-feu'],['pass','UDP','lan','lanip','123',0,'Heure (NTP)'],['pass','ICMP','lan','lanip','',0,'Test de la passerelle'],['pass','TCP','192.0.2.20','lanip','9100',0,'Mesures Prometheus'],['pass','UDP','192.0.2.20','lanip','161',0,'Supervision SNMP'],['block','any','lan','RESEAUX_PRIVES','',1,'Protection du reseau externe'],['pass','TCP','lan','any','PORTS_WEB',0,'Sortie web'],['pass','UDP','lan','any','443',0,'Sortie web QUIC'],['pass','UDP','lan','any','123',0,'Sortie NTP'],['pass','TCP/UDP','192.0.2.10','any','53',0,'DNS sortant du controleur de domaine'],['block','any','lan','any','',1,'Tout le reste est refuse']];
$i=0; foreach($R as $x){ $i+=10; $z=['enabled'=>1,'sequence'=>$i,'action'=>$x[0],'quick'=>1,'interface'=>'lan','direction'=>'in','ipprotocol'=>'inet','protocol'=>$x[1],'source_net'=>$x[2],'destination_net'=>$x[3],'log'=>$x[5],'description'=>$x[6]]; if($x[4]!=='') $z['destination_port']=$x[4]; mets($f->rules->rule->Add(),$z); } fin($f,'regles');
$n=new OPNsense\Unbound\Unbound(); mets($n->general,['enabled'=>1,'port'=>53]); foreach($n->dots->dot->iterateItems() as $u=>$x) $n->dots->dot->del($u);
mets($n->dots->dot->Add(),['enabled'=>1,'type'=>'forward','domain'=>'','server'=>'192.0.2.5','description'=>'DNS du lab']); if(isset($n->advanced->privatedomain)) $n->advanced->privatedomain='lab.example'; fin($n,'dns');
$s=new OPNsense\Syslog\Syslog(); foreach($s->destinations->destination->iterateItems() as $u=>$x) $s->destinations->destination->del($u);
mets($s->destinations->destination->Add(),['enabled'=>1,'transport'=>'udp4','hostname'=>'192.0.2.22','port'=>1514,'rfc5424'=>1,'description'=>'Graylog']); fin($s,'journaux');
$d=new OPNsense\IDS\IDS(); mets($d->general,['enabled'=>1,'ips'=>0,'promisc'=>0,'interfaces'=>'lan,wan','syslog'=>1,'AlertLogrotate'=>'W0D23','AlertSaveLogs'=>4]);
foreach(['emerging-malware.rules','emerging-exploit.rules','emerging-scan.rules','emerging-dns.rules','emerging-attack_response.rules','emerging-current_events.rules','emerging-phishing.rules','emerging-hunting.rules','emerging-dos.rules','botcc.rules','compromised.rules','drop.rules','dshield.rules'] as $r){ $k=$d->getFileNode($r); $k->enabled='1'; } fin($d,'suricata');
Config::getInstance()->save(); echo "ENREGISTRE\n";
