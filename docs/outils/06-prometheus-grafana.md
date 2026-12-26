# Prometheus, Grafana, Alertmanager et ntfy

**À quoi ça sert :** Prometheus relève des mesures, Grafana les dessine, Alertmanager trie les alertes et ntfy les affiche. Ils s’installent ensemble.

| Serveur dans le lab | Mémoire libre | Page web | Compte |
| --- | --- | --- | --- |
| SUPERVISION01 | 800 Mo | http://IP_DU_SERVEUR:3000 | admin |

## Installer

**a) L’agent de mesure**, sur chaque serveur Linux à surveiller, y compris celui-ci :

```bash
apt install -y prometheus-node-exporter
curl -s http://127.0.0.1:9100/metrics | head -3      # des lignes de texte = il marche
```

**b) Les réglages de Prometheus.** Remplacer `IP_DU_SERVEUR` par la vraie adresse :

```bash
mkdir -p /opt/mesures && cd /opt/mesures
cat > prometheus.yml <<'FIN'
global:
  scrape_interval: 30s
rule_files:
  - regles.yml
alerting:
  alertmanagers:
    - static_configs:
        - targets: ["alertmanager:9093"]
scrape_configs:
  - job_name: serveurs
    static_configs:
      - targets: ["IP_DU_SERVEUR:9100"]
        labels: {serveur: essai}
FIN
```

**c) Une première règle d’alerte et le chemin de l’alerte :**

```bash
cat > regles.yml <<'FIN'
groups:
  - name: base
    rules:
      - alert: ServeurInjoignable
        expr: up == 0
        for: 1m
        labels: {severity: critical}
        annotations:
          summary: "{{ $labels.serveur }} ne répond plus"
      - alert: DisquePresquePlein
        expr: 100 * (1 - node_filesystem_avail_bytes{mountpoint="/"} / node_filesystem_size_bytes{mountpoint="/"}) > 80
        for: 5m
        labels: {severity: warning}
        annotations:
          summary: "Disque de {{ $labels.serveur }} rempli à plus de 80 %"
FIN
cat > alertmanager.yml <<'FIN'
route:
  receiver: ntfy
  group_wait: 10s
receivers:
  - name: ntfy
    webhook_configs:
      - url: "http://ntfy/alertes?template=alertmanager"
        send_resolved: true
FIN
```

**d) Les quatre programmes :**

```bash
echo "MDP_GRAFANA=$(openssl rand -hex 8)" > .env && chmod 600 .env
cat > compose.yml <<'FIN'
services:
  prometheus:
    image: prom/prometheus:latest
    restart: unless-stopped
    ports: ["9090:9090"]
    volumes:
      - ./prometheus.yml:/etc/prometheus/prometheus.yml:ro
      - ./regles.yml:/etc/prometheus/regles.yml:ro
      - mesures:/prometheus
  alertmanager:
    image: prom/alertmanager:latest
    restart: unless-stopped
    ports: ["9093:9093"]
    volumes:
      - ./alertmanager.yml:/etc/alertmanager/alertmanager.yml:ro
  ntfy:
    image: binwiederhier/ntfy:latest
    restart: unless-stopped
    command: serve
    environment:
      NTFY_LISTEN_HTTP: ":80"
    ports: ["8090:80"]
  grafana:
    image: grafana/grafana-oss:latest
    restart: unless-stopped
    environment:
      GF_SECURITY_ADMIN_PASSWORD: ${MDP_GRAFANA}
    ports: ["3000:3000"]
    volumes:
      - grafana:/var/lib/grafana
volumes:
  mesures: {}
  grafana: {}
FIN
docker compose up -d
```

## Vérifier

```bash
docker compose exec prometheus promtool check config /etc/prometheus/prometheus.yml
curl -s http://127.0.0.1:9090/-/healthy
curl -s 'http://127.0.0.1:9090/api/v1/query?query=up' | jq '.data.result[].value[1]'
```

> **Résultat attendu :** `SUCCESS`, puis `Healthy.`, puis `"1"`. Le chiffre 1 veut dire que le serveur est joint.

## Première connexion et premier tableau

1. Lire le mot de passe : `cat .env`. Se connecter sur le port 3000 avec `admin`.
2. **Connections > Data sources > Add**, choisir **Prometheus**, URL `http://prometheus:9090`, puis **Save & test**.
3. **Dashboards > New > Import** : taper le numéro `1860`, puis **Load**, choisir la source Prometheus, **Import**. Le tableau « Node Exporter Full » s’affiche.

## Provoquer une vraie alerte

```bash
systemctl stop prometheus-node-exporter     # attendre 2 minutes
systemctl start prometheus-node-exporter    # la fin de l’alerte arrive ensuite
```

Ouvrir `http://IP_DU_SERVEUR:8090/alertes` pendant ce temps : la notification apparaît.

> **Si ça bloque :** « 0 » au lieu de « 1 » : l’adresse dans `prometheus.yml` est fausse, ou le port 9100 est fermé. Après correction : `docker compose restart prometheus`.

---

[Toutes les fiches](README.md)
