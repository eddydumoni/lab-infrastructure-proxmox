# LibreNMS

**À quoi ça sert :** surveiller le réseau par SNMP : cartes, débits, liens. Très utilisé pour les switchs et routeurs.

| Serveur dans le lab | Mémoire libre | Page web | Compte |
| --- | --- | --- | --- |
| SUPERVISION01 | 1,2 Go | http://IP_DU_SERVEUR:8000 | admin |

## Installer

```bash
mkdir -p /opt/librenms && cd /opt/librenms
cat > .env <<FIN
MDP_BASE=$(openssl rand -hex 16)
MDP_ROOT=$(openssl rand -hex 16)
MDP_CACHE=$(openssl rand -hex 16)
FIN
chmod 600 .env
cat > compose.yml <<'FIN'
x-commun: &commun
  DB_HOST: base
  DB_NAME: librenms
  DB_USER: librenms
  DB_PASSWORD: ${MDP_BASE}
  DB_TIMEOUT: "60"
  REDIS_HOST: cache
  REDIS_PASSWORD: ${MDP_CACHE}
  CACHE_DRIVER: redis
  SESSION_DRIVER: redis
  TZ: Europe/Paris
services:
  base:
    image: mariadb:11.4
    restart: unless-stopped
    command: ["--innodb-file-per-table=1", "--lower-case-table-names=0", "--character-set-server=utf8mb4", "--collation-server=utf8mb4_unicode_ci"]
    environment:
      MARIADB_ROOT_PASSWORD: ${MDP_ROOT}
      MARIADB_DATABASE: librenms
      MARIADB_USER: librenms
      MARIADB_PASSWORD: ${MDP_BASE}
    volumes:
      - base:/var/lib/mysql
  cache:
    image: valkey/valkey:8-alpine
    restart: unless-stopped
    command: ["valkey-server", "--requirepass", "${MDP_CACHE}"]
  librenms:
    image: librenms/librenms:26.12.2
    hostname: librenms
    restart: unless-stopped
    depends_on: [base, cache]
    cap_add: [NET_ADMIN, NET_RAW]
    environment: *commun
    ports: ["8000:8000"]
    volumes:
      - donnees:/data
  releve:
    image: librenms/librenms:26.12.2
    hostname: librenms-releve
    restart: unless-stopped
    depends_on: [librenms]
    cap_add: [NET_ADMIN, NET_RAW]
    environment:
      <<: *commun
      DISPATCHER_NODE_ID: releve1
      SIDECAR_DISPATCHER: "1"
    volumes:
      - donnees:/data
volumes:
  base: {}
  donnees: {}
FIN
docker compose up -d
```

`librenms` affiche le site. `releve` interroge les équipements toutes les 5 minutes.

## Vérifier

```bash
curl -sL -o /dev/null -w '%{http_code}\n' http://127.0.0.1:8000/login
```

> **Résultat attendu :** `200`, après 2 à 5 minutes de préparation.

## Première connexion

Créer le compte. La commande demande le mot de passe sans l’afficher :

```bash
docker compose exec -u librenms librenms lnms user:add -r admin admin
```

## Premier réglage : ajouter un serveur

**a) Sur le serveur à surveiller**, activer SNMP. `MA_COMMUNAUTE` est un mot secret à choisir :

```bash
apt install -y snmpd
cat > /etc/snmp/snmpd.conf <<'FIN'
agentaddress udp:161
rocommunity MA_COMMUNAUTE IP_DU_SERVEUR
rocommunity MA_COMMUNAUTE 172.16.0.0/12
sysLocation Salle de cours
sysContact admin@exemple.lan
disk / 10%
FIN
systemctl restart snmpd && systemctl enable snmpd
```

**b) Sur le serveur LibreNMS**, l’ajouter puis le relever une première fois :

```bash
cd /opt/librenms
docker compose exec -u librenms librenms lnms device:add IP_DU_CLIENT --v2c -c MA_COMMUNAUTE
docker compose exec -u librenms librenms lnms device:poll IP_DU_CLIENT
```

> **Résultat attendu :** `Added device`. Les graphiques se remplissent après 10 à 15 minutes.

> **Si ça bloque :** « Could not connect » : la communauté est différente des deux côtés, ou le port UDP 161 est bloqué. Pour tester : `apt install -y snmp`, puis `snmpwalk -v2c -c MA_COMMUNAUTE IP_DU_CLIENT sysName`.

---

[Toutes les fiches](README.md)
