import re
S = {8200: '192.0.2.15:8200', 8888: '192.0.2.15:8888', 3000: '192.0.2.20:3000', 3001: '192.0.2.20:3001', 8000: '192.0.2.20:8000', 8001: '192.0.2.20:8001', 8080: '192.0.2.20:8080', 8081: '192.0.2.30:8081', 8082: '192.0.2.30:80', 8090: '192.0.2.20:8090', 9000: '192.0.2.22:9000', 9090: '192.0.2.20:9090', 9093: '192.0.2.20:9093', 30080: '192.0.2.40:30080'}
TLS = 'ssl_certificate /etc/nginx/pki/lab.crt; ssl_certificate_key /etc/nginx/pki/lab.key; ssl_protocols TLSv1.2 TLSv1.3; include /etc/nginx/autorises.inc;'
c = '# Genere par config/https.py - acces chiffre : port HTTP + 10000\nmap $http_upgrade $suite { default upgrade; "" close; }\nserver { listen 198.51.100.50:443 ssl; %s root /srv/portail-https; location = /ca.crt { root /srv/portail; } }\n' % TLS
for p, u in S.items():
    x = ''
    if p in (8082, 30080): x += ' proxy_set_header Origin "";'
    if p == 9000: x += ' proxy_set_header X-Graylog-Server-URL https://198.51.100.50:19000/;'
    c += 'server { listen 198.51.100.50:%d ssl; %s client_max_body_size 200m;\n location / { proxy_pass http://%s; proxy_http_version 1.1; proxy_set_header Host $http_host; proxy_set_header X-Forwarded-Host $http_host; proxy_set_header X-Forwarded-Proto https; proxy_set_header X-Forwarded-For $remote_addr; proxy_set_header Upgrade $http_upgrade; proxy_set_header Connection $suite;%s proxy_redirect http://$http_host/ https://$http_host/; proxy_read_timeout 3600; } }\n' % (p + 10000, TLS, u, x)
open('/etc/nginx/conf.d/https.conf', 'w').write(c)
h = open('/srv/portail/index.html').read()
if 'ca.crt' not in h:
    h = h.replace('</main>', '<p style="margin-top:2rem"><a style="display:inline" href="https://198.51.100.50/">Portail en HTTPS</a> - <a style="display:inline" href="/ca.crt">Certificat du lab a installer une fois</a></p></main>')
    open('/srv/portail/index.html', 'w').write(h)
g = re.sub(r'http://10\.230\.5\.50:(\d+)', lambda m: 'https://198.51.100.50:%d' % (int(m[1]) + 10000), h).replace('Portail en HTTPS', 'Acces chiffre')
import os; os.makedirs('/srv/portail-https', exist_ok=True); open('/srv/portail-https/index.html', 'w').write(g)
