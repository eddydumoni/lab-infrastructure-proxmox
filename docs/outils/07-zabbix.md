# Zabbix

**À quoi ça sert :** surveiller des serveurs avec un agent : processeur, mémoire, disque, services. Zabbix fournit des centaines de modèles prêts.

| Serveur dans le lab | Mémoire libre | Page web | Compte |
| --- | --- | --- | --- |
| SUPERVISION01 | 1 Go | http://IP_DU_SERVEUR:8080 | Admin |

## Installer le serveur

```bash
mkdir -p /opt/zabbix && cd /opt/zabbix
echo "MDP_BASE=$(openssl rand -hex 16)" > .env && chmod 600 .env
cat > compose.yml <<'FIN'
x-base: &base
  DB_SERVER_HOST: base
  POSTGRES_USER: zabbix
  POSTGRES_PASSWORD: ${MDP_BASE}
  POSTGRES_DB: zabbix
services:
  base:
    image: postgres:17-alpine
    restart: unless-stopped
    environment: *base
    volumes:
      - base:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -h 127.0.0.1 -U zabbix"]
      interval: 5s
      retries: 30
  serveur:
    image: zabbix/zabbix-server-pgsql:alpine-7.0-latest
    restart: unless-stopped
    depends_on:
      base: {condition: service_healthy}
    environment: *base
    ports: ["10051:10051"]
  web:
    image: zabbix/zabbix-web-nginx-pgsql:alpine-7.0-latest
    restart: unless-stopped
    depends_on: [serveur]
    environment:
      <<: *base
      ZBX_SERVER_HOST: serveur
      PHP_TZ: Europe/Paris
    ports: ["8080:8080"]
volumes:
  base: {}
FIN
docker compose up -d
```

`x-base` évite de répéter quatre fois les mêmes lignes : `*base` les recopie.

## Vérifier

```bash
docker compose ps
docker compose logs serveur | grep -i 'server #0 started'
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:8080
```

> **Résultat attendu :** trois conteneurs `Up`, la ligne `server #0 started`, puis `200`. Attendre 2 à 3 minutes la première fois.

## Première connexion

Compte `Admin` (avec une majuscule), mot de passe d’usine `zabbix`. **Le changer tout de suite** dans **Paramètres utilisateur > Profil**.

## Premier réglage : surveiller un serveur

**a) Sur le serveur à surveiller**, installer l’agent. Remplacer les deux adresses et le nom :

```bash
apt install -y zabbix-agent2
sed -i 's/^Server=.*/Server=IP_DU_SERVEUR,172.16.0.0\/12/; s/^ServerActive=.*/ServerActive=IP_DU_SERVEUR/; s/^Hostname=.*/Hostname=NOM_DU_CLIENT/' /etc/zabbix/zabbix_agent2.conf
grep -q '^Hostname=' /etc/zabbix/zabbix_agent2.conf || echo 'Hostname=NOM_DU_CLIENT' >> /etc/zabbix/zabbix_agent2.conf
systemctl restart zabbix-agent2 && systemctl enable zabbix-agent2
```

**b) Dans Zabbix :**

1. **Collecte de données > Hôtes > Créer un hôte**.
2. Nom : le même que `NOM_DU_CLIENT`. Modèle : `Linux by Zabbix agent`. Groupe : `Linux servers`.
3. **Ajouter** une interface **Agent**, avec l’adresse `IP_DU_CLIENT` et le port 10050.
4. Attendre 2 minutes : le bouton **ZBX** devient vert.

> **À savoir :** l’hôte « Zabbix server » fourni d’usine reste rouge, car aucun agent ne tourne dans son conteneur. Il peut être désactivé.

> **Si ça bloque :** ZBX rouge : sur le serveur Zabbix, tester `curl -v telnet://IP_DU_CLIENT:10050`. « Connection refused » : l’agent est arrêté. Rien ne répond : un pare-feu bloque.

---

[Toutes les fiches](README.md)
