# Nginx et HTTPS

**À quoi ça sert :** placer une porte d’entrée unique devant les outils, avec une connexion chiffrée et des adresses autorisées.

| Serveur dans le lab | Mémoire libre | Page web | Compte |
| --- | --- | --- | --- |
| ADMIN01 | 50 Mo | https://IP_DU_SERVEUR | Aucun |

## Créer une autorité de certification

Elle signe les certificats des sites. Le poste client n’a qu’elle à accepter :

```bash
apt install -y nginx openssl
mkdir -p -m 700 /etc/nginx/pki && cd /etc/nginx/pki
openssl req -x509 -newkey rsa:4096 -nodes -days 3650 -subj '/CN=Autorite du lab' -addext 'basicConstraints=critical,CA:TRUE' -addext 'keyUsage=critical,keyCertSign,cRLSign' -keyout ca.key -out ca.crt
```

Puis le certificat du serveur. Remplacer `IP_DU_SERVEUR` :

```bash
cd /etc/nginx/pki
openssl req -newkey rsa:2048 -nodes -subj '/CN=lab.lab.example' -keyout lab.key -out lab.csr
printf 'subjectAltName=DNS:*.lab.example,IP:IP_DU_SERVEUR\nextendedKeyUsage=serverAuth\n' > ext
openssl x509 -req -in lab.csr -CA ca.crt -CAkey ca.key -CAcreateserial -days 820 -sha256 -extfile ext -out lab.crt
chmod 600 *.key
```

## Publier un outil en HTTPS

Exemple avec Grafana, installé sur le même serveur. Adapter `proxy_pass` pour un autre outil, et `allow` avec l’adresse du poste :

```bash
cat > /etc/nginx/conf.d/grafana.conf <<'FIN'
server {
  listen 13000 ssl;
  ssl_certificate /etc/nginx/pki/lab.crt;
  ssl_certificate_key /etc/nginx/pki/lab.key;
  allow IP_DU_POSTE;
  allow 127.0.0.1;
  deny all;
  location / {
    proxy_pass http://127.0.0.1:3000;
    proxy_http_version 1.1;
    proxy_set_header Host $http_host;
    proxy_set_header X-Forwarded-Proto https;
    proxy_set_header X-Forwarded-For $remote_addr;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "upgrade";
  }
}
FIN
nginx -t && systemctl restart nginx
```

## Vérifier

```bash
curl -s --cacert /etc/nginx/pki/ca.crt --resolve grafana.lab.example:13000:127.0.0.1 -o /dev/null -w '%{http_code}\n' https://grafana.lab.example:13000/login
```

> **Résultat attendu :** `200`. Ensuite, copier `ca.crt` sur le poste d’administration et l’installer dans **Autorités de certification racines de confiance**.

> **Ne jamais copier** `ca.key` **ailleurs :** celui qui l’a peut fabriquer de faux certificats.

> **Si ça bloque :** « 403 Forbidden » : l’adresse du poste manque dans `allow`. « 502 Bad Gateway » : l’outil derrière est arrêté.

---

[Toutes les fiches](README.md)
