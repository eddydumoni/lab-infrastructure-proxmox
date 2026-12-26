# NetBox

**À quoi ça sert :** tenir le registre du réseau : quelles machines existent, avec quelle adresse et quel rôle. NetBox ne surveille rien, il documente.

| Serveur dans le lab | Mémoire libre | Page web | Compte |
| --- | --- | --- | --- |
| SUPERVISION01 | 1,5 Go | http://IP_DU_SERVEUR:8001 | admin |

NetBox a besoin de deux aides : **PostgreSQL**, qui garde les données, et **Valkey**, une mémoire rapide.

## Installer

**a) Fabriquer les mots de passe internes.** À lancer une seule fois :

```bash
mkdir -p /opt/netbox && cd /opt/netbox
cat > .env <<FIN
MDP_BASE=$(openssl rand -hex 16)
MDP_CACHE=$(openssl rand -hex 16)
MDP_ADMIN=$(openssl rand -hex 8)
CLE_SECRETE=$(openssl rand -hex 32)
POIVRE=$(openssl rand -hex 32)
FIN
chmod 600 .env
```

**b) Décrire les trois programmes :**

```bash
cat > compose.yml <<'FIN'
services:
  base:
    image: postgres:17-alpine
    restart: unless-stopped
    environment:
      POSTGRES_USER: netbox
      POSTGRES_PASSWORD: ${MDP_BASE}
      POSTGRES_DB: netbox
    volumes:
      - base:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -h 127.0.0.1 -U netbox"]
      interval: 5s
      retries: 30
  cache:
    image: valkey/valkey:8-alpine
    restart: unless-stopped
    command: ["valkey-server", "--requirepass", "${MDP_CACHE}"]
  netbox:
    image: netboxcommunity/netbox:latest
    restart: unless-stopped
    depends_on:
      base: {condition: service_healthy}
      cache: {condition: service_started}
    ports:
      - "8001:8080"
    environment:
      DB_HOST: base
      DB_NAME: netbox
      DB_USER: netbox
      DB_PASSWORD: ${MDP_BASE}
      REDIS_HOST: cache
      REDIS_PASSWORD: ${MDP_CACHE}
      REDIS_DATABASE: "0"
      REDIS_CACHE_HOST: cache
      REDIS_CACHE_PASSWORD: ${MDP_CACHE}
      REDIS_CACHE_DATABASE: "1"
      SECRET_KEY: ${CLE_SECRETE}
      API_TOKEN_PEPPER_1: ${POIVRE}
      SKIP_SUPERUSER: "false"
      SUPERUSER_NAME: admin
      SUPERUSER_EMAIL: admin@exemple.lan
      SUPERUSER_PASSWORD: ${MDP_ADMIN}
      GRANIAN_WORKERS: "1"
volumes:
  base: {}
FIN
docker compose up -d
```

## Vérifier

Le premier démarrage crée toutes les tables : **attendre 3 à 10 minutes**, davantage sur un disque lent.

```bash
docker compose logs -f netbox      # Ctrl+C pour quitter
curl -sL -o /dev/null -w '%{http_code}\n' http://127.0.0.1:8001/login/
```

> **Résultat attendu :** `200`. Tant que le résultat est `000`, NetBox se prépare encore.

## Première connexion

```bash
grep MDP_ADMIN .env        # affiche le mot de passe du compte admin
```

Se connecter avec `admin`, puis changer le mot de passe dans le menu du compte, en haut à droite.

## Premier réglage : enregistrer une machine

1. **Organisation > Sites > Ajouter** : nom `Maison`.
2. **IPAM > Préfixes > Ajouter** : `192.0.2.0/24`.
3. **Virtualisation > Clusters** : créer le type `VirtualBox`, puis le cluster `PC`.
4. **Virtualisation > Machines virtuelles > Ajouter** : nom `essai`, cluster `PC`.
5. Ouvrir la machine, ajouter l’interface `eth0`, puis lui attribuer son adresse IP.

> **Si ça bloque :** « password authentication failed » : le fichier `.env` a été recréé après le premier démarrage. Lancer `docker compose down -v`, puis `docker compose up -d`.

---

[Toutes les fiches](README.md)
