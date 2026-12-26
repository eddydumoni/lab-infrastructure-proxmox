# Sauvegarde et restauration

ADMIN01 sauvegarde chaque nuit à 3 h 17 les configurations et les bases : supervision, Wazuh, Graylog, GitLab, Jenkins, AWX, OPNsense, bastion, Uptime Kuma, coffre-fort, annuaire Windows et ADMIN01. Les 7 dernières copies sont gardées dans `/srv/sauvegardes`.

```bash
systemctl start lab-sauvegarde            # lancer une sauvegarde
systemctl list-timers lab-sauvegarde.timer # prochaine exécution
ls -lh /srv/sauvegardes/*                  # voir les copies
```

## Test de restauration

Chaque dimanche à 14 h, `test-restauration` remonte les dernières bases dans des conteneurs jetables, sans réseau, et vérifie leur contenu. La production n’est pas touchée.

## Suivi

> **Limite :** les copies sont sur le même Proxmox que les machines. Si l’hôte tombe en panne, elles sont perdues aussi. En garder une copie ailleurs. De SRV-AD01, seuls l’annuaire, les stratégies et le DNS sont copiés, pas la machine entière. KALI01 n’est pas incluse.

**Mettre une copie à l’abri :** sur ADMIN01, cette commande demande une phrase secrète d’au moins 16 caractères et prépare un fichier chiffré dans `/srv/export`. Le copier ensuite sur une clé USB. La commande est prête mais n’a pas encore été essayée.

```bash
exporter-sauvegardes
```

## Restaurer

> **Avant toute restauration :** faire un instantané de la machine dans Proxmox. Ces commandes remplacent les données actuelles. Elles n’ont pas été jouées sur le lab en service.

**Zabbix et NetBox**, depuis ADMIN01 :

```bash
D=/srv/sauvegardes
ssh root@192.0.2.20 "tar xz -C /" < $(ls -t $D/supervision-config/* | head -1)
ssh root@192.0.2.20 "cd /opt/supervision; docker compose stop; docker compose rm -sf postgres; docker volume rm supervision_pg; docker compose up -d postgres; sleep 40"
zcat $(ls -t $D/supervision-postgres/* | head -1) | ssh root@192.0.2.20 "docker exec -i supervision-postgres-1 psql -q -U lab postgres"
ssh root@192.0.2.20 "cd /opt/supervision; docker compose up -d"
```

Des messages « already exists » sont normaux.

**Graylog** (flux, règles, alertes) :

```bash
D=/srv/sauvegardes
ssh root@192.0.2.22 "tar xz -C /" < $(ls -t $D/graylog-config/* | head -1)
ssh root@192.0.2.22 "docker exec -i graylog-mongodb-1 mongorestore --drop --archive --gzip" < $(ls -t $D/graylog/* | head -1)
ssh root@192.0.2.22 "cd /opt/graylog; docker compose up -d --force-recreate graylog"
```

**OPNsense :** décompresser le dernier fichier de `/srv/sauvegardes/opnsense`, puis **System > Configuration > Backups > Restore**. Recontrôler ensuite l’absence de DHCP.

**Une machine entière :** si un instantané existe, menu **Instantanés > Restaurer** dans Proxmox. C’est le plus simple après une mauvaise manipulation.
