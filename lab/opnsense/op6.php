<?php
require_once('/usr/local/opnsense/mvc/script/load_phalcon.php');
$d=new OPNsense\Core\Tunables(); $v=['vm.pageout_oom_seq'=>'240','vm.pfault_oom_attempts'=>'-1'];
foreach($d->item->iterateItems() as $n) unset($v[(string)$n->tunable]);
foreach($v as $k=>$x){ $n=$d->item->Add(); $n->tunable=$k; $n->value=$x; $n->descr='Lab : utiliser le swap avant de tuer un service'; }
$e=0; foreach($d->performValidation() as $m){ echo $m->getField().' '.$m->getMessage()."\n"; $e=1; }
if(!$e){ $d->serializeToConfig(); OPNsense\Core\Config::getInstance()->save(); echo count($v)." reglages ajoutes\n"; }
