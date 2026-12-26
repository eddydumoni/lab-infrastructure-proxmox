set -eu; export DEBIAN_FRONTEND=noninteractive LC_ALL=C.UTF-8; timedatectl set-timezone Europe/Paris || true
apt-get update -q; apt-get install -yq curl ca-certificates gnupg openssl jq
S=/root/secrets.env; touch $S; chmod 600 $S; gen(){ grep -q "^$1=" $S || echo "$1=$(openssl rand -hex ${2:-16})" >> $S; }
docker_install(){ command -v docker >/dev/null || curl -fsSL https://get.docker.com | sh; }
docker_install; for v in PG_PASSWORD MYSQL_PASSWORD MYSQL_ROOT_PASSWORD REDIS_PASSWORD GRAFANA_ADMIN_PASSWORD NETBOX_ADMIN_PASSWORD RADIUS_SECRET TACACS_KEY; do gen $v 12; done; gen NETBOX_SECRET_KEY 32; gen NETBOX_PEPPER 32
mkdir -p /opt/supervision; cd /opt/supervision; ln -sf /root/secrets.env .env
cat > init-db.sql <<'Q'
CREATE DATABASE zabbix OWNER lab;
CREATE DATABASE netbox OWNER lab;
Q
chmod 644 init-db.sql
cat > compose.yml <<'Y'
x-r: &r {restart: unless-stopped}
x-lnms: &lnms
  DB_HOST: mariadb
  DB_NAME: librenms
  DB_USER: librenms
  DB_PASSWORD: ${MYSQL_PASSWORD}
  DB_TIMEOUT: "60"
  REDIS_HOST: redis
  REDIS_PASSWORD: ${REDIS_PASSWORD}
  CACHE_DRIVER: redis
  SESSION_DRIVER: redis
  TZ: Europe/Paris
services:
  postgres:
    <<: *r
    image: postgres:17-alpine
    environment: {POSTGRES_USER: lab, POSTGRES_PASSWORD: "${PG_PASSWORD}"}
    volumes: ["pg:/var/lib/postgresql/data", "./init-db.sql:/docker-entrypoint-initdb.d/init.sql:ro"]
    healthcheck: {test: ["CMD-SHELL","pg_isready -h 127.0.0.1 -U lab -d netbox"], interval: 5s, retries: 30}
  mariadb:
    <<: *r
    image: mariadb:11.4
    command: ["--innodb-file-per-table=1","--lower-case-table-names=0","--character-set-server=utf8mb4","--collation-server=utf8mb4_unicode_ci"]
    environment: {MARIADB_ROOT_PASSWORD: "${MYSQL_ROOT_PASSWORD}", MARIADB_DATABASE: librenms, MARIADB_USER: librenms, MARIADB_PASSWORD: "${MYSQL_PASSWORD}"}
    volumes: ["my:/var/lib/mysql"]
  redis:
    <<: *r
    image: valkey/valkey:8-alpine
    command: ["valkey-server","--requirepass","${REDIS_PASSWORD}"]
  zabbix-server:
    <<: *r
    image: zabbix/zabbix-server-pgsql:alpine-7.0-latest
    depends_on: {postgres: {condition: service_healthy}}
    environment: {DB_SERVER_HOST: postgres, POSTGRES_USER: lab, POSTGRES_PASSWORD: "${PG_PASSWORD}", POSTGRES_DB: zabbix}
    ports: ["10051:10051"]
  zabbix-web:
    <<: *r
    image: zabbix/zabbix-web-nginx-pgsql:alpine-7.0-latest
    depends_on: [zabbix-server]
    environment: {ZBX_SERVER_HOST: zabbix-server, DB_SERVER_HOST: postgres, POSTGRES_USER: lab, POSTGRES_PASSWORD: "${PG_PASSWORD}", POSTGRES_DB: zabbix, PHP_TZ: Europe/Paris}
    ports: ["8080:8080"]
  grafana:
    <<: *r
    image: grafana/grafana-oss:latest
    environment: {GF_SECURITY_ADMIN_PASSWORD: "${GRAFANA_ADMIN_PASSWORD}", GF_PLUGINS_PREINSTALL: alexanderzobnin-zabbix-app}
    ports: ["3000:3000"]
    volumes: ["grafana:/var/lib/grafana"]
  librenms:
    <<: *r
    image: librenms/librenms:26.12.2
    hostname: librenms
    depends_on: [mariadb, redis]
    cap_add: [NET_ADMIN, NET_RAW]
    environment: {<<: *lnms}
    ports: ["8000:8000"]
    volumes: ["lnms:/data"]
  librenms-dispatcher:
    <<: *r
    image: librenms/librenms:26.12.2
    hostname: librenms-dispatcher
    depends_on: [librenms]
    cap_add: [NET_ADMIN, NET_RAW]
    environment: {<<: *lnms, DISPATCHER_NODE_ID: dispatcher1, SIDECAR_DISPATCHER: "1"}
    volumes: ["lnms:/data"]
  netbox:
    <<: *r
    image: netboxcommunity/netbox:latest
    depends_on: {postgres: {condition: service_healthy}, redis: {condition: service_started}}
    environment: {DB_HOST: postgres, DB_NAME: netbox, DB_USER: lab, DB_PASSWORD: "${PG_PASSWORD}", REDIS_HOST: redis, REDIS_PASSWORD: "${REDIS_PASSWORD}", REDIS_DATABASE: "0", REDIS_CACHE_HOST: redis, REDIS_CACHE_PASSWORD: "${REDIS_PASSWORD}", REDIS_CACHE_DATABASE: "1", SECRET_KEY: "${NETBOX_SECRET_KEY}", API_TOKEN_PEPPER_1: "${NETBOX_PEPPER}", SKIP_SUPERUSER: "false", SUPERUSER_NAME: admin, SUPERUSER_EMAIL: admin@lab.example, SUPERUSER_PASSWORD: "${NETBOX_ADMIN_PASSWORD}", GRANIAN_WORKERS: "1"}
    ports: ["8001:8080"]
  uptime-kuma:
    <<: *r
    image: louislam/uptime-kuma:2
    ports: ["3001:3001"]
    volumes: ["kuma:/app/data"]
volumes: {pg: {}, my: {}, grafana: {}, lnms: {}, kuma: {}}
Y
docker compose config -q; docker compose up -d; echo INSTALL-OK
