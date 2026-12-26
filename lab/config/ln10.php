<?php
// Onglet Config des equipements : historique lu dans Oxidized
foreach (['oxidized.enabled' => true, 'oxidized.url' => 'http://192.0.2.15:8888', 'oxidized.features.versioning' => true, 'oxidized.group_support' => true, 'oxidized.reload_nodes' => false] as $k => $v) LibrenmsConfig::persist($k, $v);
$d = App\Models\Device::where('hostname', '192.0.2.1')->first(); $n = app(App\ApiClients\Oxidized::class)->findNode($d); echo 'Oxidized : ', $n ? $n['full_name'] : 'introuvable', "\n";
