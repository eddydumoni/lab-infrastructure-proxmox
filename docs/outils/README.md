# Installer chaque outil séparément

Chaque fiche se suffit à elle-même : installation, vérification, première connexion, premier réglage et dépannage.

| Fiche | À quoi elle sert |
| --- | --- |
| [Créer la machine d’essai](02-machine-de-test.md) | Machine Debian 13 jetable pour essayer les outils |
| [Docker, la base de presque tout](03-docker.md) | Docker télécharge un programme déjà prêt, appelé **image**, et le lance dans une boîte isolée, le **conteneur** |
| [Uptime Kuma](04-uptime-kuma.md) | Savoir en un coup d’œil si un site ou un serveur répond |
| [NetBox](05-netbox.md) | Tenir le registre du réseau : quelles machines existent, avec quelle adresse et quel rôle |
| [Prometheus, Grafana, Alertmanager et ntfy](06-prometheus-grafana.md) | Prometheus relève des mesures, Grafana les dessine, Alertmanager trie les alertes et ntfy les affiche |
| [Zabbix](07-zabbix.md) | Surveiller des serveurs avec un agent : processeur, mémoire, disque, services |
| [LibreNMS](08-librenms.md) | Surveiller le réseau par SNMP : cartes, débits, liens |
| [Graylog](09-graylog.md) | Rassembler les journaux de tous les serveurs et y chercher un mot, une heure, une erreur |
| [Wazuh](10-wazuh.md) | Détecter les événements de sécurité sur les serveurs : connexions suspectes, fichiers modifiés, mauvais réglages |
| [GitLab](11-gitlab.md) | Garder le code et son historique, travailler à plusieurs, lancer des tests automatiques |
| [Jenkins](12-jenkins.md) | Exécuter des tâches automatiques : contrôles, constructions, tests, à heure fixe ou après un changement |
| [Kubernetes (K3s) et AWX](13-kubernetes-awx.md) | Kubernetes fait tourner des applications et les relance si elles tombent |
| [Unbound, le DNS](14-dns-unbound.md) | Donner des noms aux serveurs |
| [Nginx et HTTPS](15-nginx-https.md) | Placer une porte d’entrée unique devant les outils, avec une connexion chiffrée et des adresses autorisées |
| [Vaultwarden](16-vaultwarden.md) | Ranger les mots de passe dans un coffre chiffré |
| [Guacamole, le bastion](17-guacamole.md) | Ouvrir les serveurs en SSH ou en bureau à distance depuis le navigateur, en passant par un seul point contrôlé |
| [Ansible](18-ansible.md) | Écrire une configuration une seule fois et l’appliquer à dix serveurs |
| [OpenTofu et Terraform](19-opentofu-terraform.md) | Décrire une infrastructure dans un fichier, puis la créer ou la supprimer en une commande |
| [FreeRADIUS](20-freeradius.md) | Vérifier un nom et un mot de passe pour un équipement réseau ou un Wi-Fi d’entreprise |
| [TACACS+](21-tacacs.md) | Comme RADIUS, mais conçu pour l’administration des équipements : il peut autoriser ou refuser chaque commande |
| [OPNsense et Suricata](22-opnsense-suricata.md) | Séparer le réseau privé du reste, choisir ce qui passe, et repérer les attaques avec Suricata |
| [Windows Server et Active Directory](23-active-directory.md) | Gérer les comptes, les groupes et les règles des postes Windows depuis un seul endroit |
| [Pare-feu nftables et SSH](24-pare-feu-linux.md) | N’ouvrir que les ports utiles sur un serveur Linux et refuser les connexions par mot de passe |
| [Sauvegarder et restaurer](25-sauvegarde.md) | Retrouver les données après une erreur |
| [step-ca](26-step-ca.md) | Délivrer et renouveler les certificats HTTPS internes |
| [CrowdSec](27-crowdsec.md) | Repérer une adresse qui insiste et la bloquer |
| [Oxidized](28-oxidized.md) | Garder l’historique des configurations |

Les adresses en `192.0.2.x` sont fictives. `IP_DU_SERVEUR` et `IP_DU_CLIENT` sont à remplacer.
