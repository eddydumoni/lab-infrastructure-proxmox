# Sauvegarde et restauration

ADMIN01 sauvegarde chaque nuit à 3 h 17 les configurations et les bases : supervision, Wazuh, Graylog, GitLab, Jenkins, AWX, OPNsense, bastion, Uptime Kuma, coffre-fort, Oxidized, annuaire Windows et ADMIN01. Les 7 dernières copies sont gardées dans `/srv/sauvegardes`.

```bash
systemctl start lab-sauvegarde            # lancer une sauvegarde
systemctl list-timers lab-sauvegarde.timer # prochaine exécution
ls -lh /srv/sauvegardes/*                  # voir les copies
```

## Test de restauration

Chaque dimanche à 14 h, `test-restauration` remonte les dernières bases dans des conteneurs jetables, sans réseau, et vérifie leur contenu. La production n’est pas touchée.

## Suivi

> **Limite :** les copies sont sur le même Proxmox que les machines. Si l’hôte tombe en panne, elles sont perdues aussi. En garder une copie ailleurs. De SRV-AD01, seuls l’annuaire, les stratégies et le DNS sont copiés, pas la machine entière. KALI01 n’est pas incluse.

## Copie hors du Proxmox

```bash
exporter-sauvegardes
```

La commande demande une phrase secrète d’au moins 16 caractères, chiffre la dernière copie de chaque cible (AES-256), la relit, puis donne une adresse de téléchargement valable une heure. Une alerte part si la dernière copie a plus de 14 jours. Sans la phrase secrète, la copie est illisible.

## Reprise après la perte de l’hôte

1. Recréer les machines avec l’[installation](02-installation.md).
2. Installer les outils complémentaires : [step-ca](outils/26-step-ca.md), [CrowdSec](outils/27-crowdsec.md) et [Oxidized](outils/28-oxidized.md), puis `install -m 755 /root/lab/outils/* /usr/local/sbin/`.
3. Envoyer la copie sur ADMIN01.
4. Restaurer :

```bash
lab-restaurer ouvrir /root/lab-DATE.tar.gpg
lab-restaurer liste
lab-restaurer opnsense      # refuse une configuration avec DHCP
lab-restaurer tout          # sauf OPNsense et l’annuaire
```

| Élément | État |
| --- | --- |
| Export, relecture, réouverture | Testé |
| Uptime Kuma, Oxidized, bastion | Restaurés sur le lab en service |
| Autres cibles | Script non exécuté |
| Reconstruction complète sur un hôte neuf | Non testée |

> L’annuaire Windows doit être recréé, puis ses stratégies réimportées. Seule une sauvegarde complète de la machine (`vzdump`) le restaure à l’identique.

## Restaurer à la main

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
