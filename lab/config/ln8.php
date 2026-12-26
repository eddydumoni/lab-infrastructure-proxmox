<?php
// Peu d'equipements : peu de processus, pour menager la memoire
foreach(['service_poller_workers'=>3,'service_services_workers'=>2,'service_discovery_workers'=>1,'service_billing_enabled'=>false,'service_ping_enabled'=>false,'service_update_enabled'=>false] as $k=>$v) LibrenmsConfig::persist($k,$v); echo "reglages OK\n";
