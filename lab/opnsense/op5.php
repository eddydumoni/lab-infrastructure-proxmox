<?php
require_once('/usr/local/opnsense/mvc/script/load_phalcon.php');
$x=''; foreach(glob('/usr/local/opnsense/scripts/suricata/metadata/rules/*.xml') as $f) $x.=file_get_contents($f);
$d=new OPNsense\IDS\IDS(); $deja=[]; foreach($d->files->file->iterateItems() as $n) $deja[(string)$n->filename]=$n;
foreach(['lab.rules','ciarmy.rules','tor.rules','emerging-coinminer.rules','emerging-exploit_kit.rules','emerging-web_server.rules','emerging-sql.rules','emerging-shellcode.rules','emerging-worm.rules','emerging-user_agents.rules'] as $f){ if(strpos($x,$f)===false){ echo "absent $f\n"; continue; } $n=$deja[$f] ?? $d->files->file->Add(); $n->filename=$f; $n->enabled='1'; }
$d->disableRule('2033967');
$m=$d->performValidation(); foreach($m as $e) echo $e->getField(),' ',$e->getMessage(),"\n";
if(count($m)==0){ $d->serializeToConfig(); OPNsense\Core\Config::getInstance()->save(); echo "enregistre\n"; }
