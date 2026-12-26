# Uptime Kuma

**À quoi ça sert :** savoir en un coup d’œil si un site ou un serveur répond. C’est l’outil le plus simple : idéal pour débuter.

| Serveur dans le lab | Mémoire libre | Page web | Compte |
| --- | --- | --- | --- |
| SUPERVISION01 | 300 Mo | http://IP_DU_SERVEUR:3001 | À créer |

## Installer

```bash
mkdir -p /opt/kuma && cd /opt/kuma
cat > compose.yml <<'FIN'
services:
  kuma:
    image: louislam/uptime-kuma:2
    restart: unless-stopped
    ports:
      - "3001:3001"
    volumes:
      - donnees:/app/data
volumes:
  donnees: {}
FIN
docker compose up -d
```

## Vérifier

```bash
docker compose ps
curl -sL -o /dev/null -w '%{http_code}\n' http://127.0.0.1:3001
```

> **Résultat attendu :** un conteneur `Up`, puis `200`. Le nombre 200 veut dire « la page répond ». Attendre une minute si le résultat est `000`.

## Première connexion

1. Ouvrir `http://IP_DU_SERVEUR:3001` dans un navigateur.
2. Base de données : choisir **SQLite** (ou « embarquée »).
3. Choisir la langue, un nom d’administrateur et un mot de passe.

## Premier réglage : surveiller un site

1. **Ajouter une sonde**, type **HTTP(s)**.
2. Nom : `Debian`. URL : `https://www.debian.org`. Enregistrer : la barre devient verte.
3. Ajouter une seconde sonde avec l’adresse `http://127.0.0.1:9999`, qui n’existe pas : elle devient rouge. La détection de panne fonctionne.

---

[Toutes les fiches](README.md)
