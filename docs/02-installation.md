# Installation pas à pas

## Avant de commencer

Suivre les étapes **dans l’ordre**, sans en sauter. Ne passer à la suivante que si le résultat attendu est obtenu.

| Prérequis | Détail |
| --- | --- |
| Un serveur Proxmox VE | 24 Go de RAM libres et 300 Go de disque au total |
| Deux réseaux (ponts) | Un relié à l’extérieur (`vmbr0`), un privé sans carte physique (`vmbr1`) |
| Deux adresses libres | Une pour ADMIN01, une pour OPNsense. |
| Quatre images | Modèle de conteneur Debian 13, ISO Debian 13, ISO OPNsense, ISO Windows Server 2022 **en anglais** (les scripts utilisent les noms anglais, la langue française s’ajoute ensuite) |
| Ce dépôt | Le dossier `lab`, qui contient tous les scripts cités ici |

**Créer le réseau privé** : cliquer sur le nœud, puis **Système > Réseau > Créer > Linux Bridge**, nom `vmbr1`, sans adresse et sans port. Appliquer.

> **Règle de sécurité :** aucun serveur DHCP ne doit répondre sur le réseau externe. OPNsense en active un à l’installation. L’étape 2 montre comment l’éviter. Ne jamais brancher sa carte WAN avant le contrôle.

**Comment lire les commandes.** Le texte des blocs se copie tel quel, puis Entrée. Ce qui suit un `#` est une explication. Les mots en MAJUSCULES sont à remplacer.

## Étape 1 : ADMIN01, le poste de commande

> **But :** Créer la machine qui installera toutes les autres. **Où :** Le poste d’administration, puis ADMIN01.

**a) Créer une clé SSH sur le poste d’administration.** C’est une paire de fichiers qui remplace le mot de passe. Ouvrir PowerShell :

```powershell
ssh-keygen -t ed25519          # appuyer 3 fois sur Entrée
type $env:USERPROFILE\.ssh\id_ed25519.pub   # affiche la clé publique à copier
```

**b) Créer le conteneur.** Dans Proxmox, cliquer sur **Créer un conteneur** et remplir les onglets :

| Onglet | Valeur pour ADMIN01 |
| --- | --- |
| Général | CT ID 111, nom d’hôte `ADMIN01`, un mot de passe, coller la clé publique, garder « Non privilégié » et « Imbriqué » cochés |
| Modèle | `debian-13-standard` |
| Disques | 16 Go |
| Processeur | 2 cœurs |
| Mémoire | 512 Mo, échange 512 Mo |
| Réseau | `eth0`, pont `vmbr0`, IPv4 statique 198.51.100.50/24, passerelle 198.51.100.1 |
| DNS | Domaine `lab.example`, serveurs `192.0.2.5 8.8.8.8` |

1. Terminer sans démarrer, puis ouvrir le conteneur, menu **Réseau > Ajouter**.
2. Ajouter `eth1`, pont `vmbr1`, IPv4 statique 192.0.2.5/24, **sans passerelle**.
3. Menu **Options** : mettre « Démarrer à l’amorçage » à Oui. Puis **Démarrer**.

Un script lancé sur l’hôte Proxmox fait la même chose. Adapter d’abord les noms et adresses en haut du script :

```bash
bash lab/proxmox/creer-conteneurs.sh cle.pub        # crée ADMIN01 seulement
```

**c) Récupérer ce dépôt**, une fois connecté en `root` sur ADMIN01 :

```bash
apt update && apt install -y git
git clone https://github.com/eddydumoni/lab-infrastructure-proxmox.git
cp -r lab-infrastructure-proxmox/lab /root/lab && cd /root/lab
```

Les adresses du dépôt sont fictives. Les remplacer **une seule fois** dans tous les scripts :

```bash
bash adapter.sh IP_ADMIN01 IP_WAN_OPNSENSE PASSERELLE IP_DU_POSTE PREFIXE_PRIVE
# exemple : bash adapter.sh 192.168.1.50 192.168.1.51 192.168.1.1 192.168.1.10 192.168.50
```

```bash
bash 01-admin01.sh
```

Ce script installe Ansible, crée la clé SSH d’ADMIN01, démarre le DNS, fabrique les certificats et ouvre le portail.

> **Résultat attendu :** la ligne `ADMIN01 EST PRET`, suivie d’une clé qui commence par `ssh-ed25519`. **La copier dans un fichier texte** : elle servira pour chaque serveur.

**d) Vérifier :**

```bash
dig +short grafana.lab.example @192.0.2.5     # doit répondre 192.0.2.20
ls /srv/portail                                  # doit montrer ca.crt et index.html
```

> **Si ça bloque :** « refused » dans `dig` : lancer `systemctl status unbound`. Page web refusée : le poste n’a pas l’adresse indiquée dans `/etc/nginx/autorises.inc`.

## Étape 2 : OPNsense, le pare-feu

> **But :** Protéger le lab et lui donner internet, sans DHCP. **Où :** Console Proxmox, puis ADMIN01.

> **Étape la plus délicate.** Elle suit cet ordre exprès : cartes débranchées, réseau privé d’abord, réseau externe en dernier.

**a) Créer la VM.** Cliquer sur **Créer une VM** :

| Onglet | Valeur pour FW-OPNSENSE |
| --- | --- |
| Général | VM ID 112, nom `FW-OPNSENSE` |
| Système d’exploitation | ISO OPNsense, type **Other** |
| Système | Contrôleur VirtIO SCSI single |
| Disques | 20 Go, cache Write back |
| Processeur | 2 cœurs, type `host` |
| Mémoire | 2048 Mo, ballooning décoché |
| Réseau | Pont **vmbr1**, modèle VirtIO, **« Déconnecté » coché** |

Avant de démarrer : **Matériel > Ajouter > Carte réseau**, pont **vmbr0**, modèle VirtIO, **« Déconnecté » coché** aussi.

**b) Installer.** Démarrer, ouvrir la console, se connecter avec le compte `installer` (mot de passe d’usine `opnsense`), puis :

1. Choisir **Install (UFS)**.
2. Choisir le disque de 20 Go et confirmer.
3. **Root Password** : définir un mot de passe solide.
4. **Complete Install**, puis retirer l’ISO et redémarrer.

**c) Régler les cartes.** Se connecter en `root`. Un menu numéroté s’affiche :

1. Choix **1** (Assign interfaces) : pas de LAGG, pas de VLAN, WAN = `vtnet1`, LAN = `vtnet0`.
2. Choix **2** (Set interface IP), LAN : pas de DHCP client, adresse `192.0.2.1`, masque `24`, pas de passerelle. À la question « enable the DHCP server on LAN? », **répondre** `n`.
3. Choix **2**, WAN : pas de DHCP client, adresse `198.51.100.254`, masque `24`, passerelle `198.51.100.1`, pas de DHCP.

**d) Brancher le réseau privé seulement.** Dans Proxmox, **Matériel > net0**, décocher « Déconnecté ». `net1` reste débranchée. Depuis le poste d’administration, ouvrir un tunnel par ADMIN01 :

```bash
ssh -L 8443:192.0.2.1:443 root@198.51.100.50     # laisser cette fenêtre ouverte
```

Aller sur **https://127.0.0.1:8443**, accepter l’alerte du certificat, se connecter en `root`, puis :

1. **Services > Dnsmasq DNS & DHCP > General** : décocher **Enable**, puis **Apply**. Vérifier aussi que **Services > Kea DHCP** est désactivé.
2. **System > Access > Users > root** : coller la clé d’ADMIN01 dans **Authorized keys**.
3. **System > Settings > Administration** : cocher **Enable Secure Shell** et **Permit root user login**, laisser le mot de passe refusé, enregistrer.

**e) Appliquer la configuration du lab** depuis ADMIN01 :

```bash
cd /root/lab/opnsense
bash installer.sh base
ssh root@192.0.2.1 reboot
# attendre que la console affiche de nouveau « login: »
bash installer.sh dhcp
```

> **Résultat attendu :** `Aucun serveur DHCP : OK`. Si un avertissement s’affiche, **ne pas brancher net1** et revenir au point d.

**f) Brancher le réseau externe** : **Matériel > net1**, décocher « Déconnecté ». Puis, sur ADMIN01 :

```bash
ssh root@192.0.2.1 ping -c 2 8.8.8.8     # 0.0% packet loss
bash installer.sh dhcp                       # recontrôler
```

**Règles appliquées**, lues de haut en bas. La première qui correspond gagne :

| Action | Source | Destination | Service |
| --- | --- | --- | --- |
| Autoriser | ADMIN01, bastion | Pare-feu | SSH, web |
| Bloquer | Lab | Pare-feu | SSH, web |
| Autoriser | Lab | Pare-feu | DNS, NTP, ping |
| Autoriser | SUPERVISION01 | Pare-feu | 9100, SNMP |
| Bloquer | Lab | Réseaux privés | Tout |
| Autoriser | Lab | Internet | HTTP, HTTPS, NTP |
| Autoriser | SRV-AD01 | Internet | DNS |
| Bloquer | Lab | Tout | Tout le reste |

## Étape 3 : créer les conteneurs

> **But :** Préparer les cinq serveurs Linux légers. **Où :** Proxmox.

Répéter la fenêtre **Créer un conteneur** avec ces valeurs. Pour tous : modèle `debian-13-standard`, 2 cœurs, pont `vmbr1`, passerelle 192.0.2.1, DNS 192.0.2.5, domaine `lab.example`. **Coller la clé d’ADMIN01** dans « Clef(s) SSH publique(s) ».

| ID | Nom | Adresse | RAM | Échange | Disque |
| --- | --- | --- | --- | --- | --- |
| 121 | BASTION01 | 192.0.2.15/24 | 768 Mo | 512 Mo | 16 Go |
| 116 | SUPERVISION01 | 192.0.2.20/24 | 3328 Mo | 2048 Mo | 40 Go |
| 117 | WAZUH01 | 192.0.2.21/24 | 2816 Mo | 1024 Mo | 30 Go |
| 118 | GRAYLOG01 | 192.0.2.22/24 | 3072 Mo | 1024 Mo | 30 Go |
| 119 | DEVOPS01 | 192.0.2.30/24 | 4352 Mo | 2048 Mo | 40 Go |

Les démarrer, puis vérifier depuis ADMIN01 que chacun répond **et** sort sur internet :

```bash
for i in 15 20 21 22 30; do ssh root@192.0.2.$i 'echo "$(hostname) $(curl -s -o /dev/null -w %{http_code} https://deb.debian.org)"'; done
```

> **Résultat attendu :** cinq lignes, par exemple `SUPERVISION01 200`.

> **Si ça bloque :** « Permission denied » : la clé n’a pas été collée. L’ajouter dans `/root/.ssh/authorized_keys` par la console Proxmox. « 000 » : revoir la passerelle et l’étape 2.

## Étape 4 : SUPERVISION01

> **But :** Installer Zabbix, Grafana, LibreNMS, NetBox et Uptime Kuma. **Où :** ADMIN01.

`lancer.sh` copie le script sur le serveur et le démarre. `etat.sh` montre où il en est.

```bash
cd /root/lab
bash lancer.sh supervision01
bash etat.sh 20          # à relancer jusqu’à voir INSTALL-OK
```

**Ce que fait le script :** il installe Docker, invente les mots de passe internes dans `/root/secrets.env`, écrit `/opt/supervision/compose.yml`, puis lance les conteneurs. Un fichier Compose décrit chaque programme : son image, ses ports, ses données.

> **Résultat attendu :** `INSTALL-OK`, puis une dizaine de conteneurs marqués `Up`. NetBox peut mettre plusieurs minutes à répondre la première fois.

**FreeRADIUS et TACACS+**, sur le même serveur :

```bash
scp aaa.sh test-aaa.sh root@192.0.2.20:/root/
ssh root@192.0.2.20 bash /root/aaa.sh
ssh root@192.0.2.20 bash /root/test-aaa.sh
```

> **Si ça bloque :** Une image ne se télécharge pas : relancer `ssh root@192.0.2.20 "cd /opt/supervision && docker compose up -d"`. Pour lire l’erreur d’un conteneur : `docker logs NOM --tail 30`.

## Étape 5 : WAZUH01 et GRAYLOG01

> **But :** Installer la sécurité et les journaux. **Où :** ADMIN01.

Les installer **l’un après l’autre** : sur un disque lent, deux installations en même temps échouent souvent.

```bash
bash lancer.sh wazuh01
bash etat.sh 21          # attendre INSTALL-OK
bash lancer.sh graylog01
bash etat.sh 22          # attendre INSTALL-OK
```

Le mot de passe du compte `admin` de Wazuh est créé par l’installateur. Pour le lire une fois, puis le ranger dans le coffre-fort :

```bash
ssh root@192.0.2.21 "tar -axf wazuh-install-files.tar wazuh-install-files/wazuh-passwords.txt -O" | less
```

> **Choix technique :** la recherche de vulnérabilités de Wazuh est désactivée, car sa base saturait le disque partagé.

## Étape 6 : DEVOPS01

> **But :** Installer GitLab et Jenkins. **Où :** ADMIN01.

```bash
bash lancer.sh devops01
bash etat.sh 30          # GitLab est long à installer
scp gitlab-inscription.sh root@192.0.2.30:/root/
ssh root@192.0.2.30 bash /root/gitlab-inscription.sh   # ferme l’inscription libre
```

> **Résultat attendu :** `INSTALL-OK`, puis `inscription ouverte : false`.

## Étape 7 : K3S01, Kubernetes et AWX

> **But :** Installer une vraie VM Debian, puis Kubernetes. **Où :** Console Proxmox, puis ADMIN01.

Une VM est nécessaire ici : Kubernetes ne fonctionne pas bien dans un conteneur non privilégié.

1. **Créer une VM** : ID 120, nom `K3S01`, ISO Debian 13, disque 40 Go VirtIO, 2 cœurs `host`, 4096 Mo, pont `vmbr1`.
2. Démarrer et choisir **Install**. Langue française, clavier français.
3. Réseau : la configuration automatique échoue, c’est normal sans DHCP. Choisir la saisie manuelle : `192.0.2.40/24`, passerelle `192.0.2.1`, DNS `192.0.2.5`.
4. Nom `K3S01`, domaine `lab.example`, mot de passe root, un utilisateur.
5. Partitionnement : disque entier, une seule partition. Logiciels : décocher le bureau, cocher **serveur SSH** et **utilitaires usuels**.

Après le redémarrage, se connecter en `root` dans la console et installer la clé d’ADMIN01 :

```bash
mkdir -p -m 700 /root/.ssh
wget -qO- http://192.0.2.5:8000/cle.pub >> /root/.ssh/authorized_keys
```

Puis, sur ADMIN01 :

```bash
bash lancer.sh k3s01
bash etat.sh 40
ssh root@192.0.2.40 kubectl get pods -n awx    # à répéter
```

> **Résultat attendu :** des lignes `Running` pour `awx-web` et `awx-task`. AWX répond ensuite sur le port 30080.

## Étape 8 : SRV-AD01, l’annuaire Windows

> **But :** Installer Windows Server et créer le domaine. **Où :** Console Proxmox.

| Réglage de la VM | Valeur |
| --- | --- |
| Général | ID 115, nom `SRV-AD01` |
| Système d’exploitation | ISO Windows Server 2022 |
| Disque | 40 Go en **SATA**, cache Write back, **sans** « Discard » |
| Processeur et mémoire | 2 cœurs `host`, 2560 Mo |
| Réseau | Pont `vmbr1`, modèle **Intel E1000** |

1. Démarrer sur l’ISO et choisir **Windows Server 2022 Standard (Desktop Experience)**.
2. Installation personnalisée, disque de 40 Go, puis mot de passe Administrateur.

Ouvrir **PowerShell en administrateur** et donner l’adresse fixe et le nom :

```powershell
New-NetIPAddress -InterfaceAlias (Get-NetAdapter).Name -IPAddress 192.0.2.10 -PrefixLength 24 -DefaultGateway 192.0.2.1
Set-DnsClientServerAddress -InterfaceAlias (Get-NetAdapter).Name -ServerAddresses 192.0.2.5
Rename-Computer SRV-AD01 -Restart
```

**Passer en français**, si l’ISO est en anglais. La seconde commande attend la fin de la première puis redémarre :

```bash
iex (irm http://192.0.2.5:8000/fr.ps1)
iex (irm http://192.0.2.5:8000/fr2.ps1)
```

**Créer le domaine** `ad.lab.example` :

```bash
iex (irm http://192.0.2.5:8000/ad.ps1)
```

Le serveur redémarre. Un second script s’exécute tout seul : unités d’organisation, groupes, règles de mot de passe, audit, agent Wazuh et mesures Prometheus. Pour suivre :

```powershell
Get-Content C:\Lab\ad2.log -Tail 5 -Wait
```

> **Résultat attendu :** `RESULTAT domaine=ad.lab.example OU=8 wazuh=Running exporter=Running`.

**Autoriser ADMIN01 à l’administrer** en SSH, par clé uniquement. Cela sert à la sauvegarde :

```bash
iex (irm http://192.0.2.5:8000/acces.ps1)
```

```bash
win /root/lab/windows/etat.ps1        # sur ADMIN01, affiche l’état de SRV-AD01
```

> **À conserver :** le mot de passe de restauration de l’annuaire est dans `C:\Lab\recuperation-ad.txt`. Le recopier dans le coffre-fort, puis supprimer le fichier.

## Étape 9 : KALI01 (facultatif)

VM ID 114, ISO Kali, 20 Go, 1024 Mo, pont `vmbr1`, adresse 192.0.2.50/24. Même installation que Debian. Ajouter ensuite la clé d’ADMIN01 comme pour K3S01.

> **Cadre légal :** aucun scan ni test sans autorisation écrite.

## Étape 10 : agents, journaux et bastion

> **But :** Relier tous les serveurs Linux à la supervision. **Où :** ADMIN01.

**Ansible** lit la liste `hosts.yml` et applique un fichier appelé « playbook ». Vérifier d’abord qu’il joint tout le monde :

```bash
cd /root/lab/ansible
ansible -i hosts.yml parc -m ping
```

> **Résultat attendu :** sept fois `"ping": "pong"`.

Puis lancer les playbooks, un par un :

```bash
ansible-playbook -i hosts.yml base.yml          # agents, SNMP, fail2ban, mises à jour
ansible-playbook -i hosts.yml journaux.yml      # envoi des journaux vers Graylog
ansible-playbook -i hosts.yml wazuh.yml         # règles de détection
ansible-playbook -i hosts.yml snmp-disque.yml   # espace disque
ansible-playbook -i hosts.yml horaires-maj.yml  # une machine à la fois, la nuit
ansible-playbook -i hosts.yml bastion.yml       # Guacamole
```

> **Résultat attendu :** à la fin de chacun, `failed=0` sur toutes les lignes.

**Créer les connexions du bastion** et le relevé de ses sessions :

```bash
scp guac.py root@192.0.2.15:/root/
ssh root@192.0.2.15 python3 /root/guac.py                  # BASTION OK
scp ../bastion-mesures root@192.0.2.15:/usr/local/sbin/
ssh root@192.0.2.15 'chmod 755 /usr/local/sbin/bastion-mesures; echo "* * * * * root /usr/local/sbin/bastion-mesures" > /etc/cron.d/bastion-mesures'
```

- **8 connexions prêtes :** 7 en SSH et SRV-AD01 en bureau à distance.
- **Compte dédié :** le bastion utilise `exploitation`, dont la clé n’est valable que depuis 192.0.2.15.
- **Traçabilité :** chaque session est enregistrée et gardée 30 jours.

**Terminer OPNsense** (mesures, envoi vers Wazuh, règles Suricata du lab, mémoire d’échange) :

```bash
cd /root/lab/opnsense
bash installer.sh complet
ssh root@192.0.2.1 reboot
# après le redémarrage :
bash installer.sh dhcp
veille-parefeu regles
```

> **Résultat attendu :** `Aucun serveur DHCP : OK`, puis `lab_parefeu_service{service="suricata"} 1`.

## Étape 11 : mots de passe, alertes et tableaux

> **But :** Choisir les mots de passe et activer les alertes. **Où :** ADMIN01.

**a) Un seul mot de passe pour tous les comptes administrateur.** La commande le demande deux fois sans l’afficher. Douze caractères au minimum :

```bash
scp /root/lab/outils/librenms-purge-admin root@192.0.2.20:/usr/local/sbin/
mot-de-passe-lab
```

Elle ajoute aussi les serveurs dans Zabbix et ouvre la réception des journaux dans Graylog.

**b) Prometheus, Alertmanager, ntfy et les tableaux Grafana :**

```bash
cd /root/lab
bash alerting/wz.sh                              # accès de Grafana à Wazuh, en lecture seule
scp -r alerting root@192.0.2.20:/opt/
scp supervision/grafana.override.yml root@192.0.2.20:/opt/supervision/compose.override.yml
ssh root@192.0.2.20 'cd /opt/alerting && docker compose up -d; cd /opt/supervision && docker compose up -d grafana'
```

Ouvrir http://198.51.100.50:3000 : la page d’accueil montre l’état du lab.

![Page d’accueil Grafana : tout l’état du lab sur un écran](images/grafana-accueil.png)

## Étape 12 : configurer les outils

> **But :** Remplir et régler chaque outil par script. **Où :** ADMIN01.

Lancer les commandes **une par une**. Chacune peut être relancée sans créer de doublon.

```bash
cd /root/lab
bash ansible/inventaire.sh                       # premières fiches NetBox et LibreNMS
for f in netbox2 netbox3; do bash config/nb.sh /root/lab/config/$f.py; done
bash config/netbox-jeton.sh                      # accès en lecture pour Ansible
for n in 1 2 3 6 7 8 9; do bash config/ln.sh /root/lab/config/ln$n.php; done   # LibreNMS
bash config/kuma.sh                              # sondes et page d’état
```

```bash
bash config/wazuh.sh                             # groupes, conservation
bash config/wazuh2.sh                            # Docker et notes CIS
```

```bash
bash config/gitlab.sh                            # crée le projet et publie le code
scp config/runner.sh root@192.0.2.30:/root/ && ssh root@192.0.2.30 bash /root/runner.sh
bash config/jenkins.sh
comptes-lab                                      # comptes Uptime Kuma et Jenkins
```

```bash
ssh-keygen -q -t ed25519 -N "" -C awx -f /root/.ssh/awx
cd ansible && ansible-playbook -i hosts.yml awx-acces.yml && cd ..
bash config/awx.sh                               # projet, tâches et horaires
bash config/awx2.sh                              # liste des serveurs lue dans NetBox
bash config/awx-py.sh config/awx3.py
```

```bash
bash config/coffre.sh                            # coffre-fort Vaultwarden
bash config/disque.sh                            # moins d’écritures, utile si le disque est lent
```

Le détail de ce que règle chaque script se trouve dans les [fiches par outil](outils/README.md).

## Étape 13 : fermer les portes

> **But :** Activer le pare-feu et le durcissement de chaque serveur. **Où :** ADMIN01.

À faire **en dernier**, quand tout fonctionne. Prendre d’abord un instantané de chaque machine dans Proxmox, menu **Instantanés**.

```bash
cd /root/lab/ansible
ansible-playbook -i hosts.yml parefeu.yml -f 6
ansible-playbook -i hosts.yml durcissement.yml
```

> **Filet de sécurité :** si le pare-feu coupe l’accès, il se désactive tout seul au bout de 3 minutes.

Ensuite, le poste d’administration n’entre plus en SSH sur ADMIN01 : passer par le bastion, https://198.51.100.50:8444, ou par la console Proxmox.

## Étape 14 : automatiser et contrôler

> **But :** Lancer les sauvegardes et vérifier l’ensemble. **Où :** ADMIN01.

```bash
cd /root/lab
bash 02-taches.sh                  # programme les tâches de nuit
systemctl start lab-sauvegarde     # première sauvegarde, assez longue
test-restauration                  # prouve qu’elle est utilisable
bash tests.sh                      # tous les services doivent répondre 200
bash opnsense/installer.sh dhcp    # dernier contrôle DHCP
```

> **Terminé.** Installer le certificat du lab sur le poste, créer le compte du coffre-fort, puis mettre une copie des sauvegardes ailleurs ([sauvegarde](04-sauvegarde.md)).
