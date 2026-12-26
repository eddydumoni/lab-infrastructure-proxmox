# Guacamole, le bastion

**À quoi ça sert :** ouvrir les serveurs en SSH ou en bureau à distance depuis le navigateur, en passant par un seul point contrôlé.

| Serveur dans le lab | Mémoire libre | Page web | Compte |
| --- | --- | --- | --- |
| BASTION01 | 600 Mo | http://IP_DU_SERVEUR:8085/guacamole | guacadmin |

## Installer

```bash
mkdir -p /opt/bastion/init && cd /opt/bastion
echo "MDP_BASE=$(openssl rand -hex 16)" > .env && chmod 600 .env
docker run --rm guacamole/guacamole:1.6.0 /opt/guacamole/bin/initdb.sh --postgresql > init/01.sql
grep -c 'CREATE TABLE' init/01.sql       # doit afficher un nombre supérieur à 20
cat > compose.yml <<'FIN'
services:
  base:
    image: postgres:17-alpine
    restart: unless-stopped
    environment:
      POSTGRES_DB: guacamole
      POSTGRES_USER: guacamole
      POSTGRES_PASSWORD: ${MDP_BASE}
    volumes:
      - base:/var/lib/postgresql/data
      - ./init:/docker-entrypoint-initdb.d:ro
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -h 127.0.0.1 -U guacamole"]
      interval: 5s
      retries: 30
  guacd:
    image: guacamole/guacd:1.6.0
    restart: unless-stopped
  guacamole:
    image: guacamole/guacamole:1.6.0
    restart: unless-stopped
    depends_on:
      base: {condition: service_healthy}
      guacd: {condition: service_started}
    environment:
      GUACD_HOSTNAME: guacd
      POSTGRESQL_ENABLED: "true"
      POSTGRESQL_HOSTNAME: base
      POSTGRESQL_DATABASE: guacamole
      POSTGRESQL_USERNAME: guacamole
      POSTGRESQL_PASSWORD: ${MDP_BASE}
    ports:
      - "8085:8080"
volumes:
  base: {}
FIN
docker compose up -d
```

## Vérifier

```bash
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:8085/guacamole/
```

> **Résultat attendu :** `200` après une à deux minutes.

## Première connexion

Compte `guacadmin`, mot de passe `guacadmin`. **À changer immédiatement :** ce compte est connu de tous. Menu en haut à droite, **Paramètres > Préférences**.

## Premier réglage : une connexion SSH

1. **Paramètres > Connexions > Nouvelle connexion**.
2. Nom : `essai`. Protocole : **SSH**.
3. Nom d’hôte : l’adresse du serveur. Port : `22`. Nom d’utilisateur : le tien. Enregistrer.
4. Revenir à l’accueil et cliquer sur `essai` : le terminal s’ouvre dans la page.

> **Si ça bloque :** Page qui tourne sans fin : la base a été créée sans le fichier `01.sql`. Lancer `docker compose down -v`, vérifier que `init/01.sql` n’est pas vide, puis `docker compose up -d`.

---

[Toutes les fiches](README.md)
