# Infrastructure d'entreprise sur Proxmox

[![Vérification](https://github.com/eddydumoni/lab-infrastructure-proxmox/actions/workflows/verification.yml/badge.svg)](https://github.com/eddydumoni/lab-infrastructure-proxmox/actions/workflows/verification.yml)
![Proxmox](https://img.shields.io/badge/Proxmox_VE-9-E57000?logo=proxmox&logoColor=white)
![Debian](https://img.shields.io/badge/Debian-13-A81D33?logo=debian&logoColor=white)
![OPNsense](https://img.shields.io/badge/OPNsense-26.7-D94F00?logo=opnsense&logoColor=white)
![Windows Server](https://img.shields.io/badge/Windows_Server-2022-0078D4)
![Ansible](https://img.shields.io/badge/Ansible-EE0000?logo=ansible&logoColor=white)
![Wazuh](https://img.shields.io/badge/Wazuh-4.14-005CF6)
![Kubernetes](https://img.shields.io/badge/K3s-326CE5?logo=kubernetes&logoColor=white)

Dix machines reproduisent le système d'information d'une petite entreprise : pare-feu, annuaire, supervision, journaux, détection d'intrusion, bastion, sauvegardes et déploiement continu. L'ensemble tient dans 24 Go de mémoire.

![Architecture réseau](docs/images/architecture.png)

> **Adresses fictives.** Toutes les adresses IP et tous les noms de domaine de ce dépôt ont été remplacés par des valeurs réservées à la documentation ([RFC 5737](https://www.rfc-editor.org/rfc/rfc5737) et [RFC 2606](https://www.rfc-editor.org/rfc/rfc2606)). Aucun mot de passe ni jeton n'y figure.

## Résultats

| Fonction | Résultat constaté |
| --- | --- |
| Alerte sur une panne réelle de service | Reçue dans ntfy, chaîne Telegram validée |
| Test de restauration | 16 sauvegardes sur 16 restaurées dans des conteneurs jetables ou relues |
| Copie chiffrée hors site | Créée, relue et rouverte ; mauvaise phrase refusée |
| Restauration réelle | Uptime Kuma, Oxidized et bastion remis en place |
| Blocage automatique | Adresse d'essai bloquée sur deux serveurs par CrowdSec |
| Durcissement CIS des serveurs Linux | De 42 à 47 % avant, de 52 à 58 % après |
| Déploiement de GitLab à Kubernetes | Réussi, avec validation humaine |
| Déploiement d'une version cassée | Refusé, version précédente conservée automatiquement |
| Détection Suricata transmise à Wazuh et Graylog | Test de détection reçu dans les deux outils |
| Disponibilité | 29 sondes Uptime Kuma, 25 règles d'alerte Prometheus |

## Aperçu

| Accueil Grafana | Sécurité Wazuh dans Grafana |
| --- | --- |
| ![État général du lab](docs/images/grafana-accueil.png) | ![Événements de sécurité](docs/images/grafana-securite.png) |
| **Déploiement GitLab** | **Active Directory** |
| ![Pipeline GitLab](docs/images/gitlab-pipeline.png) | ![Supervision Windows](docs/images/grafana-windows.png) |

## Composants

| Domaine | Outils |
| --- | --- |
| Réseau et accès | OPNsense, Suricata, Unbound, Nginx, Guacamole, FreeRADIUS, TACACS+ |
| Identités et secrets | Active Directory, Vaultwarden, step-ca (ACME) |
| Supervision | Prometheus, Alertmanager, Grafana, Zabbix, LibreNMS, Uptime Kuma, ntfy |
| Sécurité et journaux | Wazuh, Graylog, CrowdSec, fail2ban, nftables |
| Inventaire et historique | NetBox, source de l'inventaire Ansible, et Oxidized |
| Automatisation | Ansible, AWX, GitLab CE, Jenkins, K3s |

## Documentation

| Document | Contenu |
| --- | --- |
| [1. Architecture](docs/01-architecture.md) | Rôle de chaque serveur, réseaux, flux et choix techniques |
| [2. Installation](docs/02-installation.md) | Reconstruction complète, étape par étape |
| [3. Sécurité](docs/03-securite.md) | Mesures en place et limites |
| [4. Sauvegarde](docs/04-sauvegarde.md) | Sauvegarde, copie chiffrée et reprise après sinistre |
| [5. Exploitation](docs/05-exploitation.md) | Routine, commandes utiles et dépannage |
| [Fiches par outil](docs/outils/README.md) | Installer chaque outil : 27 fiches |
| [Schéma modifiable](schemas/architecture.drawio) | Architecture et flux, au format [draw.io](https://app.diagrams.net) |

## Organisation du code

```text
lab/
├── ansible/       Durcissement, pare-feu, agents, journaux, bastion, AWX
├── alerting/      Prometheus, Alertmanager, ntfy et tableaux Grafana
├── opnsense/      Règles, passerelle, journaux et règles Suricata
├── windows/       Active Directory, stratégies, sauvegarde de l'annuaire
├── config/        NetBox, LibreNMS, GitLab, AWX, Wazuh, Uptime Kuma
├── deploiement/   Application de démonstration sur Kubernetes
├── jenkins/       Configuration par code et contrôles réguliers
├── outils/        Sauvegarde, test de restauration, mots de passe
└── *.sh           Installation de chaque serveur
```

## Démarrage rapide

**Prérequis :** Proxmox VE, 24 Go de mémoire, 300 Go de disque, deux réseaux et deux adresses libres.

```bash
git clone https://github.com/eddydumoni/lab-infrastructure-proxmox.git
cp -r lab-infrastructure-proxmox/lab /root/lab && cd /root/lab

# Remplacer les adresses fictives par les adresses réelles
bash adapter.sh IP_ADMIN01 IP_WAN_OPNSENSE PASSERELLE IP_DU_POSTE PREFIXE_PRIVE

# Préparer le poste de commande, puis suivre docs/02-installation.md
bash 01-admin01.sh
```

## Incident résolu

Après un rechargement à chaud des règles, Suricata et le DNS du pare-feu s'arrêtaient ensemble.

- **Cause :** le rechargement garde deux jeux de règles en mémoire. Le système manquait de mémoire et arrêtait des processus.
- **Correction :** fichier d'échange de 2 Go, mise à jour avec arrêt propre de Suricata.
- **Prévention :** un contrôle toutes les 5 minutes relance les services et envoie une alerte.

## Limites connues

- Les scripts viennent du lab en service. Ils n'ont pas été rejoués ensemble sur un Proxmox neuf.
- Un seul hyperviseur : pas de haute disponibilité.
- Suricata fonctionne en détection, sans blocage.
- Les outils ne sont pas encore reliés à Active Directory.

## Crédits

Icônes : [Dashboard Icons](https://github.com/homarr-labs/dashboard-icons) (Apache 2.0) et [Tabler Icons](https://github.com/tabler/tabler-icons) (MIT). Les logos appartiennent à leurs éditeurs respectifs.

## Auteur

Eddy Dumoni, étudiant en Bac+3 Systèmes, Réseaux et Cloud Computing.
