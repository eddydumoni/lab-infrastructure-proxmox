scp -q /root/lab/config/kuma.js root@192.0.2.20:/tmp/
ssh -n root@192.0.2.20 'C=supervision-uptime-kuma-1; docker cp -q /tmp/kuma.js $C:/app/k.js && docker exec $C node k.js && docker exec $C rm k.js; docker restart $C >/dev/null'
