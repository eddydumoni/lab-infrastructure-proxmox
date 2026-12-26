ssh -n root@192.0.2.20 'grep -q ^WAZUH_GRAFANA= /root/secrets.env || echo WAZUH_GRAFANA=Gf1.$(openssl rand -hex 14) >> /root/secrets.env; . /root/secrets.env; echo $WAZUH_GRAFANA' | ssh root@192.0.2.21 'read -r P; C=/etc/wazuh-indexer/certs; A="curl -s -k --cert $C/admin.pem --key $C/admin-key.pem -H Content-Type:application/json"; U=https://127.0.0.1:9200/_plugins/_security/api
$A -XPUT $U/roles/grafana_lecture -d "{\"cluster_permissions\":[\"cluster_composite_ops_ro\",\"cluster_monitor\"],\"index_permissions\":[{\"index_patterns\":[\"wazuh-alerts-*\"],\"allowed_actions\":[\"read\",\"indices_monitor\",\"indices:admin/mappings/get\",\"indices:admin/get\"]}]}"; echo
printf "{\"password\":\"%s\"}" "$P" | $A -XPUT $U/internalusers/grafana -d @-; echo
$A -XPUT $U/rolesmapping/grafana_lecture -d "{\"users\":[\"grafana\"]}"; echo
printf "[Socket]\nListenStream=192.0.2.21:9201\nFreeBind=yes\n[Install]\nWantedBy=sockets.target\n" > /etc/systemd/system/indexer-grafana.socket
printf "[Service]\nExecStart=/usr/lib/systemd/systemd-socket-proxyd 127.0.0.1:9200\n" > /etc/systemd/system/indexer-grafana.service
systemctl daemon-reload; systemctl enable -q --now indexer-grafana.socket; systemctl is-active indexer-grafana.socket
printf "user = \"grafana:%s\"\n" "$P" | curl -s -k -K - "https://192.0.2.21:9201/wazuh-alerts-*/_count"; echo'
