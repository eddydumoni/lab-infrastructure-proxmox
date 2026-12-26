# Docker, la base de presque tout

**À quoi ça sert :** Docker télécharge un programme déjà prêt, appelé **image**, et le lance dans une boîte isolée, le **conteneur**. Pas besoin d’installer ses dépendances à la main.

## Installer

```bash
curl -fsSL https://get.docker.com | sh
```

## Vérifier

```bash
docker run --rm hello-world
docker compose version
```

> **Résultat attendu :** le message `Hello from Docker!`, puis un numéro de version.

## Comprendre un fichier Compose

Le fichier `compose.yml` décrit ce qu’il faut lancer. Exemple commenté :

```bash
services:                  # la liste des programmes
  site:                    # un nom au choix
    image: nginx:alpine    # le programme à télécharger
    restart: unless-stopped   # redémarre avec la machine
    ports:
      - "8088:80"          # port du serveur : port dans le conteneur
    volumes:
      - donnees:/data      # dossier conservé même si le conteneur est supprimé
volumes:
  donnees: {}
```

> **Les espaces comptent.** Un fichier `.yml` utilise deux espaces par niveau et jamais la touche Tab.

## Les commandes à retenir

À lancer dans le dossier qui contient `compose.yml`, par exemple `cd /opt/netbox` :

| Commande | Effet |
| --- | --- |
| `docker compose up -d` | Télécharge et démarre |
| `docker compose ps` | Montre ce qui tourne |
| `docker compose logs --tail 50` | Montre les derniers messages, donc les erreurs |
| `docker compose restart` | Redémarre |
| `docker compose down` | Arrête, en gardant les données |
| `docker compose down -v` | Arrête et **efface les données** |
| `docker compose pull && docker compose up -d` | Met à jour |

> **Si ça bloque :** « port is already allocated » : un autre programme utilise ce port. Le trouver avec `ss -lntp`. « no space left on device » : `docker system prune` libère les images inutilisées.

---

[Toutes les fiches](README.md)
