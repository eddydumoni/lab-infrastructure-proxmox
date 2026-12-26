# Fichier d'echange : evite que Suricata soit tue pendant le chargement des regles
cat > /tmp/sw.php <<'P'
<?php require_once('/usr/local/opnsense/mvc/script/load_phalcon.php'); $c=OPNsense\Core\Config::getInstance(); $o=$c->object(); if(!isset($o->system->use_swap_file)) $o->system->addChild('use_swap_file','1'); else $o->system->use_swap_file='1'; $c->save(); echo "option enregistree\n";
P
php /tmp/sw.php; rm /tmp/sw.php; grep -rn "swap" /usr/local/etc/rc /usr/local/etc/rc.subr.d /usr/local/etc/rc.syshook.d /usr/local/etc/inc/*.inc 2>/dev/null | cut -c1-150 | head -12
[ -f /usr/swap0 ] || dd if=/dev/zero of=/usr/swap0 bs=1m count=2048 2>/dev/null; chmod 600 /usr/swap0
swapinfo | grep -q md || swapon /dev/$(mdconfig -a -t vnode -f /usr/swap0)
swapinfo -h; configctl ids start; sleep 20; configctl ids status; top -b -o res | head -14 | tail -9
