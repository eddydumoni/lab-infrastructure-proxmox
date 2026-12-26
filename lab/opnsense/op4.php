<?php
require_once('/usr/local/opnsense/mvc/script/load_phalcon.php');
$s=new OPNsense\Syslog\Syslog();
foreach($s->destinations->destination->iterateItems() as $u=>$x) if((string)$x->description=='Wazuh') $s->destinations->destination->del($u);
$n=$s->destinations->destination->Add();
foreach(['enabled'=>'1','transport'=>'udp4','program'=>'suricata,audit','hostname'=>'192.0.2.21','port'=>'514','rfc5424'=>'0','description'=>'Wazuh'] as $k=>$v) $n->$k=$v;
$m=$s->performValidation(); foreach($m as $e) echo $e->getField(),' ',$e->getMessage(),"\n";
if(count($m)==0){ $s->serializeToConfig(); OPNsense\Core\Config::getInstance()->save(); echo "enregistre\n"; }
