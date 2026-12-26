<?php
// Ajoute a root la cle d'Oxidized, limitee a la lecture de config.xml. Argument : ligne authorized_keys en base64.
require_once('/usr/local/opnsense/mvc/script/load_phalcon.php');
use OPNsense\Core\Config;
$l=trim(base64_decode($argv[1])); if(strpos($l,'command="cat /conf/config.xml"')===false) exit("cle refusee\n");
$c=Config::getInstance()->object();
foreach($c->system->user as $u) if((string)$u->name==='root'){
  $k=array_filter(array_map('trim',explode("\n",base64_decode((string)$u->authorizedkeys))),fn($x)=>$x!==''&&strpos($x,'/conf/config.xml')===false);
  $k[]=$l; $u->authorizedkeys=base64_encode(implode("\n",$k)."\n"); echo count($k)," cles pour root\n";
}
Config::getInstance()->save(['description'=>'Lab : cle de lecture pour Oxidized']);
passthru('/usr/local/opnsense/scripts/auth/sync_user.php -u root'); echo "synchronise\n";
