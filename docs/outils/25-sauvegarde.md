# Sauvegarder et restaurer

**À quoi ça sert :** retrouver les données après une erreur. Un outil sans sauvegarde n’est pas terminé.

| Serveur dans le lab | Mémoire libre | Page web | Compte |
| --- | --- | --- | --- |
| ADMIN01 | Aucune | Aucune | Aucun |

## Sauvegarder une base et les réglages

Exemple avec NetBox. Même méthode pour Zabbix et Guacamole, en changeant le dossier et le nom de la base :

```bash
mkdir -p -m 700 /srv/sauvegardes && cd /opt/netbox
J=$(date +%F)
docker compose exec -T base pg_dump -U netbox netbox | gzip > /srv/sauvegardes/netbox-$J.sql.gz
tar czf /srv/sauvegardes/netbox-reglages-$J.tar.gz .env compose.yml
ls -lh /srv/sauvegardes
```

## Restaurer

```bash
cd /opt/netbox
docker compose stop netbox
docker compose exec -T base dropdb -U netbox --force netbox
docker compose exec -T base createdb -U netbox netbox
zcat /srv/sauvegardes/netbox-DATE.sql.gz | docker compose exec -T base psql -q -U netbox netbox
docker compose start netbox
```

> **Exercice :** créer une machine dans NetBox, sauvegarder, la supprimer, restaurer. Elle doit revenir.

## Les autres outils

| Outil | Commande de sauvegarde |
| --- | --- |
| LibreNMS | `docker compose exec -T base sh -c 'mariadb-dump -uroot -p"$MARIADB_ROOT_PASSWORD" librenms' \| gzip > librenms.sql.gz` |
| Graylog | `docker compose exec -T mongodb mongodump --quiet --archive --gzip --db graylog > graylog.gz`, et copier `graylog.env` |
| GitLab | `gitlab-backup create`, et copier le dossier `/etc/gitlab` |
| Wazuh | `tar czf wazuh.tar.gz /var/ossec/etc /etc/wazuh-indexer /etc/wazuh-dashboard` |
| Uptime Kuma, Jenkins | Arrêter le conteneur, puis copier son volume dans `/var/lib/docker/volumes` |

## Tous les jours, automatiquement

```bash
crontab -e
# ajouter cette ligne : chaque nuit à 3 h
0 3 * * * cd /opt/netbox && docker compose exec -T base pg_dump -U netbox netbox | gzip > /srv/sauvegardes/netbox-$(date +\%F).sql.gz
```

---

[Toutes les fiches](README.md)
