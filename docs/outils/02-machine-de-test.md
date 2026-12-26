# Créer la machine d’essai

**Prends 2 processeurs, 4 Go de mémoire et 40 Go de disque.** Cela suffit pour chaque outil installé seul. Pour GitLab et AWX, compte 6 Go, et 8 Go pour être à l’aise.

## Installer Debian

1. Télécharger l’image **netinst** de Debian 13 sur debian.org.
2. VirtualBox : **Nouvelle**, type Debian 64 bits, choisir l’image, cocher **« Skip Unattended Installation »**. Dans **Réseau**, choisir **Accès par pont**.
3. Démarrer et choisir **Install**. Langue française, clavier français.
4. Nom de machine : `essai`. Domaine : laisser vide. Donner un mot de passe à **root** et créer un utilisateur.
5. Disque entier, une seule partition.
6. Logiciels : décocher le bureau, cocher **serveur SSH** et **utilitaires usuels**.

## S’y connecter

Dans la fenêtre de la machine, se connecter en `root` et lire son adresse :

```bash
hostname -I          # adresse à utiliser comme IP_DU_SERVEUR
```

Puis, depuis PowerShell sur le poste d’administration, avec l’utilisateur créé pendant l’installation :

```bash
ssh ton_utilisateur@IP_DU_SERVEUR
su -                 # demande le mot de passe root
```

Le signe `#` à la fin de la ligne indique que la session est administrateur. **Toutes les commandes du guide se tapent en administrateur.**

## Préparer le système

```bash
apt update && apt -y upgrade
apt install -y curl ca-certificates gnupg openssl nano jq
timedatectl set-timezone Europe/Paris
```

**Faire une photo de la machine :** VirtualBox, menu **Instantanés > Prendre**. Elle permet de revenir en arrière en un clic après chaque essai.

> **Si ça bloque :** « Temporary failure resolving » : pas d’internet ou pas de DNS. Vérifier avec `ping -c 2 8.8.8.8`, puis lire `/etc/resolv.conf`.

---

[Toutes les fiches](README.md)
