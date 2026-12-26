<?php
// LibreNMS n'alerte que pour le reseau : les serveurs sont suivis par Prometheus et Zabbix
use App\Models\AlertRule; use App\Models\Device;
$n = AlertRule::where(fn($q) => $q->where('name', 'like', 'Disque%')->orWhere('name', 'like', 'Processeur%')->orWhere('name', 'Equipement redemarre'))->update(['disabled' => 1]);
$fw = Device::where('hostname', '192.0.2.1')->value('device_id');
foreach (AlertRule::where('name', 'Equipement injoignable')->get() as $r) { $r->devices()->sync([$fw]); }
echo "$n regles mises en sommeil, pare-feu $fw\n";
