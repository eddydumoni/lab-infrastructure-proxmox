<?php
use Illuminate\Support\Facades\DB;
foreach(['dashboards','users_widgets','services','alert_schedule','alert_schedulables'] as $n){ echo "$n: "; foreach(DB::select("show columns from $n") as $c) echo $c->Field.($c->Null=='NO'&&$c->Default===null?'*':'').' '; echo "\n"; }
echo implode(' ',array_map('basename',glob('/opt/librenms/app/Http/Controllers/Widgets/*')))."\n"; echo json_encode(DB::table('users_widgets')->limit(2)->get())."\n"; echo implode(' ',array_map('basename',glob('/usr/lib/monitoring-plugins/check_*')))."\n";
foreach(App\Models\Device::all() as $d) echo $d->device_id,$d->sysName,' ';
