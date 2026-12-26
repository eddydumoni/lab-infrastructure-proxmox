for t in zabbix:8080 grafana:3000/login librenms:8000/login netbox:8001/login/ kuma:3001/ graylog:9000 gitlab:80/users/sign_in jenkins:8081/login; do printf '%-28s %s\n' $t "$(curl -sL -m 30 -o /dev/null -w '%{http_code} en %{time_total}s' http://${t%%:*}.lab.example:${t#*:})"; done
printf '%-28s %s\n' wazuh:443 "$(curl -skL -m 30 -o /dev/null -w '%{http_code}' https://wazuh.lab.example)"
