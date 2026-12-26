set -eu; export DEBIAN_FRONTEND=noninteractive LC_ALL=C.UTF-8; timedatectl set-timezone Europe/Paris || true
apt-get update -q; apt-get install -yq curl ca-certificates gnupg openssl jq
S=/root/secrets.env; touch $S; chmod 600 $S; gen(){ grep -q "^$1=" $S || echo "$1=$(openssl rand -hex ${2:-16})" >> $S; }
docker_install(){ command -v docker >/dev/null || curl -fsSL https://get.docker.com | sh; }
docker_install; gen GRAYLOG_PASSWORD_SECRET 48; gen GRAYLOG_ADMIN_PASSWORD 12; . $S
mkdir -p /opt/graylog; cd /opt/graylog
printf 'GRAYLOG_PASSWORD_SECRET=%s\nGRAYLOG_ROOT_PASSWORD_SHA2=%s\n' "$GRAYLOG_PASSWORD_SECRET" "$(printf %s "$GRAYLOG_ADMIN_PASSWORD" | sha256sum | cut -d' ' -f1)" > graylog.env
chmod 600 graylog.env; cat > compose.yml <<'Y'
services:
  mongodb:
    image: mongo:7.0
    restart: unless-stopped
    command: ["--wiredTigerCacheSizeGB","0.25"]
    volumes: ["mongo:/data/db"]
  opensearch:
    image: opensearchproject/opensearch:2.19.3
    restart: unless-stopped
    environment:
      OPENSEARCH_JAVA_OPTS: "-Xms768m -Xmx768m"
      discovery.type: single-node
      action.auto_create_index: "false"
      DISABLE_SECURITY_PLUGIN: "true"
      DISABLE_INSTALL_DEMO_CONFIG: "true"
    volumes: ["os:/usr/share/opensearch/data"]
  graylog:
    image: graylog/graylog:7.0
    restart: unless-stopped
    depends_on: [mongodb, opensearch]
    env_file: graylog.env
    environment:
      GRAYLOG_SERVER_JAVA_OPTS: "-Xms640m -Xmx640m"
      GRAYLOG_HTTP_EXTERNAL_URI: "http://192.0.2.22:9000/"
      GRAYLOG_ELASTICSEARCH_HOSTS: "http://opensearch:9200"
      GRAYLOG_MONGODB_URI: "mongodb://mongodb:27017/graylog"
      GRAYLOG_ROOT_TIMEZONE: Europe/Paris
    ports: ["9000:9000","1514:1514/udp","1514:1514","12201:12201/udp"]
    volumes: ["gl:/usr/share/graylog/data"]
volumes: {mongo: {}, os: {}, gl: {}}
Y
docker compose up -d; echo INSTALL-OK
