<?php
// Interfaces virtuelles de Docker et Kubernetes exclues
LibrenmsConfig::persist('bad_if_regexp',['/^veth/','/^br-/','/^docker/','/^cni/','/^flannel/','/^lo$/','/^enc0/','/^pflog/','/^pfsync/']);
foreach(Illuminate\Support\Facades\DB::table('services')->where('service_status','!=',0)->get() as $s) echo $s->service_name,' ',$s->service_status,' ',$s->service_message,"\n";
foreach(App\Models\Port::where('device_id',App\Models\Device::where('hostname','192.0.2.1')->value('device_id'))->get() as $p) echo $p->ifName,' ',$p->ifOperStatus,' ',$p->ifInOctets_rate,' ',$p->deleted,"\n";
