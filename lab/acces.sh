IP=198.51.100.50; echo "${*:-203.0.113.10}" | tr ' ' '\n' | sed 's/.*/allow &;/' > /etc/nginx/autorises.inc; echo 'deny all;' >> /etc/nginx/autorises.inc
mkdir -p /etc/nginx/stream.d; grep -q stream.d /etc/nginx/nginx.conf || echo 'stream { include /etc/nginx/stream.d/*.conf; }' >> /etc/nginx/nginx.conf
: > /etc/nginx/stream.d/lab.conf
for m in 8080=20:8080 3000=20:3000 8000=20:8000 8001=20:8001 3001=20:3001 8443=21:443 8444=15:8080 8888=15:8888 8446=1:443 8081=30:8081 8082=30:80 30080=40:30080 8090=20:8090 9090=20:9090 9093=20:9093; do echo "server { listen $IP:${m%%=*}; include /etc/nginx/autorises.inc; proxy_pass 192.0.2.${m#*=}; }" >> /etc/nginx/stream.d/lab.conf; done
sed -i "/:8444;/s#:8444;#:8444 ssl; ssl_certificate /etc/nginx/pki/lab.crt; ssl_certificate_key /etc/nginx/pki/lab.key; ssl_protocols TLSv1.2 TLSv1.3;#" /etc/nginx/stream.d/lab.conf
rm -f /etc/nginx/conf.d/mon-ip.conf
cat > /etc/nginx/conf.d/graylog.conf <<N
server { listen $IP:9000; include /etc/nginx/autorises.inc; client_max_body_size 20m;
 location / { proxy_pass http://192.0.2.22:9000; proxy_set_header Host \$http_host; proxy_set_header X-Graylog-Server-URL http://$IP:9000/; proxy_set_header X-Forwarded-For \$remote_addr; } }
N
nginx -t && systemctl restart nginx
printf "server { listen 198.51.100.50:80 default_server; include /etc/nginx/autorises.inc; root /srv/portail; }\n" > /etc/nginx/conf.d/portail.conf; nginx -t && systemctl restart nginx
