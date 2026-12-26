<?php
require_once('/usr/local/opnsense/mvc/script/load_phalcon.php');
use OPNsense\Core\Config;
$C=trim(fgets(STDIN)); $c=Config::getInstance()->object(); $c->interfaces->lan->ipaddr='192.0.2.1';
function fin($m,$n){ $e=0; foreach($m->performValidation() as $x){ echo "$n : ".$x->getField().' '.$x->getMessage()."\n"; $e++; } if(!$e){ $m->serializeToConfig(); echo "$n OK\n"; } }
$n=new OPNsense\NodeExporter\General(); foreach($n->iterateItems() as $k=>$v) echo $k.' '; $n->enabled='1'; if(isset($n->listenaddress)) $n->listenaddress='0.0.0.0'; fin($n,'node_exporter');
$s=new OPNsense\Netsnmp\General(); foreach($s->iterateItems() as $k=>$v) echo $k.' '; $s->enabled='1'; $s->community=$C; if(isset($s->syslocation)) $s->syslocation='Lab'; fin($s,'snmp');
Config::getInstance()->save(); echo "SAUVE\n";
