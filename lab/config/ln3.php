<?php
use Illuminate\Support\Facades\DB;
$t=DB::table('alert_transports')->where('transport_name','Alertmanager')->value('transport_id');
$o=DB::table('alert_operations')->where('name','Lab - notifications')->value('id') ?: DB::table('alert_operations')->insertGetId(['name'=>'Lab - notifications','default_operation_step_duration_seconds'=>3600,'notifications_suppressed'=>0]);
foreach(['problem','recovery'] as $i=>$p){
 if(DB::table('alert_operation_segments')->where(['alert_operation_id'=>$o,'operation_phase'=>$p])->exists()) continue;
 $s=DB::table('alert_operation_segments')->insertGetId(['alert_operation_id'=>$o,'position'=>$i,'operation_phase'=>$p,'escalation_step_from'=>1,'escalation_step_to'=>1,'start_in_seconds'=>0,'step_duration_seconds'=>0]);
 DB::table('alert_operation_transport_map')->insert(['segment_id'=>$s,'transport_or_group_id'=>$t,'target_type'=>'single']);
}
echo DB::table('alert_rules')->update(['alert_operation_id'=>$o])," regles\n";
$l=App\Models\Location::where('location','Lab Proxmox')->first(); $d=App\Models\Device::where('hostname','192.0.2.1')->first(); $d->override_sysLocation=1; $d->location_id=$l->id; $d->save(); echo $d->fresh()->location->location,"\n";
echo shell_exec('grep -rhoE "target_type.{0,70}" /opt/librenms/app /opt/librenms/LibreNMS | sort -u | head -12');
