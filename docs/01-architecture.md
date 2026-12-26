# Architecture

![Architecture réseau](images/architecture.png)

## Réseaux

| Réseau | Plage fictive | Rôle |
| --- | --- | --- |
| Externe | `198.51.100.0/24` | Accès du poste d'administration et sortie internet. Seuls ADMIN01 et OPNsense y sont. |
| Privé | `192.0.2.0/24` | Tous les serveurs, invisibles depuis le réseau externe. |

Toutes les adresses sont fixes. Aucun serveur DHCP ne fonctionne dans le lab, et un contrôle automatique le vérifie toutes les 5 minutes.

## Serveurs

| Serveur | Type | Mémoire | Rôle | Effet d'un arrêt |
| --- | --- | --- | --- | --- |
| ADMIN01 | Conteneur | 512 Mo | Ansible, DNS, portail, certificats, sauvegardes | Plus d'accès web ni de noms |
| FW-OPNSENSE | VM | 2 Go | Filtrage, NAT, DNS, Suricata | Plus d'internet pour les serveurs |
| BASTION01 | Conteneur | 768 Mo | Guacamole, Vaultwarden | Administration par la console Proxmox |
| SRV-AD01 | VM | 2,5 Go | Active Directory, DNS du domaine | Plus de connexion avec un compte du domaine |
| SUPERVISION01 | Conteneur | 3,25 Go | Zabbix, LibreNMS, Prometheus, Grafana, NetBox, Uptime Kuma, RADIUS, TACACS+ | Plus d'alertes |
| WAZUH01 | Conteneur | 2,75 Go | Détection et conformité | Plus de détection |
| GRAYLOG01 | Conteneur | 3 Go | Journaux centralisés | Journaux de la période perdus |
| DEVOPS01 | Conteneur | 4,25 Go | GitLab CE, Jenkins | Plus de publication de code |
| K3S01 | VM | 4 Go | Kubernetes, AWX, application de démonstration | Plus de tâches automatiques |
| KALI01 | VM | 1 Go | Poste de test | Aucun |

## Flux

![Flux entre les serveurs](images/flux.png)

## Choix techniques

| Choix | Raison |
| --- | --- |
| Conteneurs LXC pour la plupart des serveurs | Moins de mémoire qu'une VM |
| VM pour Kubernetes, OPNsense et Windows | Besoin de leur propre noyau |
| Une seule base PostgreSQL pour Zabbix et NetBox | Économie de mémoire |
| NetBox comme source de l'inventaire | Une seule liste de machines à tenir à jour |
| Alertmanager comme point de passage des alertes | Regroupement et suppression des doublons |
| Validation manuelle avant déploiement | Aucun changement en ligne sans accord humain |
