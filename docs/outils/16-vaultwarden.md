# Vaultwarden

**À quoi ça sert :** ranger les mots de passe dans un coffre chiffré. Il fonctionne avec les applications Bitwarden.

| Serveur dans le lab | Mémoire libre | Page web | Compte |
| --- | --- | --- | --- |
| BASTION01 | 100 Mo | https://IP_DU_SERVEUR:18200 | À créer |

**Avant :** faire la [fiche nginx-https](15-nginx-https.md), car le coffre refuse de fonctionner sans HTTPS.

## Installer

```bash
mkdir -p /opt/coffre && cd /opt/coffre
cat > compose.yml <<'FIN'
services:
  vaultwarden:
    image: vaultwarden/server:latest-alpine
    restart: unless-stopped
    environment:
      DOMAIN: "https://IP_DU_SERVEUR:18200"
      SIGNUPS_ALLOWED: "true"
      INVITATIONS_ALLOWED: "false"
      SHOW_PASSWORD_HINT: "false"
    ports:
      - "127.0.0.1:8200:80"
    volumes:
      - donnees:/data
volumes:
  donnees: {}
FIN
docker compose up -d
sed 's/listen 13000/listen 18200/; s/127.0.0.1:3000/127.0.0.1:8200/' /etc/nginx/conf.d/grafana.conf > /etc/nginx/conf.d/coffre.conf
nginx -t && systemctl reload nginx
```

## Vérifier et créer le compte

```bash
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:8200/alive        # 200
```

1. Ouvrir `https://IP_DU_SERVEUR:18200` et créer le compte.
2. **Noter le mot de passe principal** en lieu sûr : personne ne peut le récupérer.
3. Fermer les inscriptions avec les commandes ci-dessous.

```bash
cd /opt/coffre
sed -i 's/SIGNUPS_ALLOWED: "true"/SIGNUPS_ALLOWED: "false"/' compose.yml
docker compose up -d
```

---

[Toutes les fiches](README.md)
