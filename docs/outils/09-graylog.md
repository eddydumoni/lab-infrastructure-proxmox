# Graylog

**À quoi ça sert :** rassembler les journaux de tous les serveurs et y chercher un mot, une heure, une erreur.

| Serveur dans le lab | Mémoire libre | Page web | Compte |
| --- | --- | --- | --- |
| GRAYLOG01 | 3 Go | http://IP_DU_SERVEUR:9000 | admin |

Graylog a deux aides : **OpenSearch**, qui range et cherche les messages, et **MongoDB**, qui garde les réglages.

## Installer

**a) Choisir le mot de passe du compte admin.** Il est demandé sans être affiché. Graylog n’en garde qu’une empreinte :

```bash
mkdir -p /opt/graylog && cd /opt/graylog
read -rsp 'Mot de passe admin : ' M; echo
cat > graylog.env <<FIN
GRAYLOG_PASSWORD_SECRET=$(openssl rand -hex 48)
GRAYLOG_ROOT_PASSWORD_SHA2=$(printf %s "$M" | sha256sum | cut -d' ' -f1)
FIN
unset M; chmod 600 graylog.env
```

**b) Les programmes.** Remplacer `IP_DU_SERVEUR` :

```bash
cat > compose.yml <<'FIN'
services:
  mongodb:
    image: mongo:7.0
    restart: unless-stopped
    command: ["--wiredTigerCacheSizeGB", "0.25"]
    volumes:
      - mongo:/data/db
  opensearch:
    image: opensearchproject/opensearch:2.19.3
    restart: unless-stopped
    environment:
      OPENSEARCH_JAVA_OPTS: "-Xms768m -Xmx768m"
      discovery.type: single-node
      action.auto_create_index: "false"
      DISABLE_SECURITY_PLUGIN: "true"
      DISABLE_INSTALL_DEMO_CONFIG: "true"
    volumes:
      - recherche:/usr/share/opensearch/data
  graylog:
    image: graylog/graylog:7.0
    restart: unless-stopped
    depends_on: [mongodb, opensearch]
    env_file: graylog.env
    environment:
      GRAYLOG_SERVER_JAVA_OPTS: "-Xms640m -Xmx640m"
      GRAYLOG_HTTP_EXTERNAL_URI: "http://IP_DU_SERVEUR:9000/"
      GRAYLOG_ELASTICSEARCH_HOSTS: "http://opensearch:9200"
      GRAYLOG_MONGODB_URI: "mongodb://mongodb:27017/graylog"
      GRAYLOG_ROOT_TIMEZONE: Europe/Paris
    ports:
      - "9000:9000"
      - "1514:1514/udp"
    volumes:
      - graylog:/usr/share/graylog/data
volumes:
  mongo: {}
  recherche: {}
  graylog: {}
FIN
docker compose up -d
```

## Vérifier

```bash
docker compose logs graylog | grep 'server up and running'
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:9000
```

> **Résultat attendu :** `Graylog server up and running`, puis `200`. Compter 2 à 5 minutes.

## Premier réglage : recevoir des journaux

**a) Ouvrir la porte d’entrée**, avec le compte `admin` :

1. **System > Inputs**, choisir **Syslog UDP**, puis **Launch new input**.
2. Titre `Serveurs`, adresse `0.0.0.0`, port `1514`. Enregistrer.
3. Si un assistant s’ouvre, garder les choix par défaut et terminer par **Start Input**. L’entrée doit afficher **Running**.

**b) Sur chaque serveur**, envoyer les journaux :

```bash
apt install -y rsyslog
cat > /etc/rsyslog.d/90-graylog.conf <<'FIN'
*.info action(type="omfwd" target="IP_DU_SERVEUR" port="1514" protocol="udp" template="RSYSLOG_SyslogProtocol23Format")
FIN
systemctl restart rsyslog
logger 'bonjour graylog'
```

**c) Dans Search**, taper `bonjour` : le message apparaît.

> **Si ça bloque :** Rien n’arrive : vérifier l’heure du serveur avec `timedatectl`, puis chercher sur « les 24 dernières heures ». OpenSearch redémarre en boucle : il manque de mémoire, ou il faut lancer `sysctl -w vm.max_map_count=262144`.

---

[Toutes les fiches](README.md)
