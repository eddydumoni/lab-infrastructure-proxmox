#!/bin/bash
# Active les taches automatiques : sauvegarde, test de restauration, veille du pare-feu
cd "$(dirname "$0")"; cp systemd/* /etc/systemd/system/; systemctl daemon-reload
for t in lab-sauvegarde test-restauration veille-parefeu regles-suricata; do systemctl enable --now $t.timer; done
systemctl list-timers --no-pager | grep -E 'lab-|test-|veille|suricata'
