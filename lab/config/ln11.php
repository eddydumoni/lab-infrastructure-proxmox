<?php
// Carte du reseau avec trafic en direct (Overview > Maps > Custom Maps). Relancable.
use App\Models\{CustomMap, CustomMapNode, CustomMapEdge, Device, Ipv4Address};
$P = '192.0.2.'; $nom = 'Reseau du lab';
CustomMap::where('name', $nom)->get()->each->delete();
$m = new CustomMap; $m->name = $nom; $m->menu_group = 'Lab'; $m->width = '1500px'; $m->height = '760px'; $m->node_align = 10; $m->edge_separation = 10; $m->reverse_arrows = 0; $m->legend_x = 90; $m->legend_y = 60; $m->legend_steps = 5; $m->legend_font_size = 12; $m->legend_hide_invalid = 1; $m->legend_hide_overspeed = 1; $m->background_type = 'color'; $m->background_data = ['color' => '#f8fafc'];
$m->options = ['interaction' => ['dragNodes' => false, 'dragView' => true, 'zoomView' => true], 'manipulation' => ['enabled' => false], 'physics' => ['enabled' => false]];
$m->newnodeconfig = ['borderWidth' => 1, 'color' => ['border' => '#2B7CE9', 'background' => '#D2E5FF'], 'font' => ['color' => '#343434', 'size' => 14, 'face' => 'arial'], 'icon' => [], 'label' => true, 'shape' => 'box', 'size' => 25];
$m->newedgeconfig = ['arrows' => ['to' => ['enabled' => true]], 'smooth' => ['type' => 'dynamic'], 'font' => ['color' => '#343434', 'size' => 12, 'face' => 'arial', 'align' => 'horizontal'], 'label' => true];
$m->save(); $N = [];
$n = function ($k, $l, $x, $y, $ip = null, $img = null, $bg = '#FFFFFF', $bd = '#1D4ED8') use ($m, &$N, $P) {
    $o = new CustomMapNode; $o->custom_map_id = $m->custom_map_id; $o->device_id = $ip ? Device::where('hostname', $P . $ip)->value('device_id') : null; $o->label = $l; $o->style = $img ? 'image' : 'box'; $o->image = $img ? "/images/$img" : ''; $o->size = 28; $o->border_width = 2; $o->text_face = 'arial'; $o->text_size = 15; $o->text_colour = '#0f172a'; $o->colour_bg = $bg; $o->colour_bdr = $bd; $o->x_pos = $x; $o->y_pos = $y; $o->save(); $N[$k] = $o; };
$e = function ($a, $b, $adr) use ($m, &$N) {
    $o = new CustomMapEdge; $o->custom_map_id = $m->custom_map_id; $o->custom_map_node1_id = $N[$a]->custom_map_node_id; $o->custom_map_node2_id = $N[$b]->custom_map_node_id; $o->port_id = $adr ? Ipv4Address::where('ipv4_address', $adr)->value('port_id') : null; $o->reverse = 0; $o->style = 'dynamic'; $o->showpct = 0; $o->showbps = $o->port_id ? 1 : 0; $o->text_face = 'arial'; $o->text_size = 12; $o->text_colour = '#334155'; $o->text_align = 'horizontal'; $o->mid_x = intdiv($N[$a]->x_pos + $N[$b]->x_pos, 2); $o->mid_y = intdiv($N[$a]->y_pos + $N[$b]->y_pos, 2); $o->save(); return $o->port_id; };
$n('ecole', "Reseau de l'ecole", 750, 60, null, null, '#E2E8F0', '#475569');
$n('adm', 'ADMIN01', 450, 210, 5, 'os/debian.svg'); $n('fw', 'FW-OPNSENSE', 1050, 210, 1, 'custommap/icons/firewall.svg');
$n('lan', 'Reseau prive du lab 192.0.2.0/24', 750, 390, null, null, '#DBEAFE');
$x = 120; foreach (['BASTION01' => 15, 'SRV-AD01' => 10, 'SUPERVISION01' => 20, 'WAZUH01' => 21, 'GRAYLOG01' => 22, 'DEVOPS01' => 30, 'K3S01' => 40] as $l => $i) { $i == 10 ? $n($l, $l, $x, 620, null, null, '#FFFFFF', '#94A3B8') : $n($l, $l, $x, 620, $i, 'os/debian.svg'); $x += 210; }
$c = 0; $c += (bool) $e('adm', 'ecole', '198.51.100.50'); $c += (bool) $e('fw', 'ecole', '198.51.100.254'); $c += (bool) $e('adm', 'lan', $P . 5); $c += (bool) $e('fw', 'lan', $P . 1);
foreach (['BASTION01' => 15, 'SRV-AD01' => 10, 'SUPERVISION01' => 20, 'WAZUH01' => 21, 'GRAYLOG01' => 22, 'DEVOPS01' => 30, 'K3S01' => 40] as $l => $i) $c += (bool) $e($l, 'lan', $P . $i);
// module applications actif, puis nouvelle decouverte
LibrenmsConfig::persist('discovery_modules.applications', true); LibrenmsConfig::persist('poller_modules.applications', true);
echo 'Carte ', $m->custom_map_id, ' : ', count($N), " noeuds, $c liens mesures\n";
