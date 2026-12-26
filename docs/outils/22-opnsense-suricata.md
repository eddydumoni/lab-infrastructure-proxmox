# OPNsense et Suricata

**À quoi ça sert :** séparer le réseau privé du reste, choisir ce qui passe, et repérer les attaques avec Suricata.

| Serveur dans le lab | Mémoire libre | Page web | Compte |
| --- | --- | --- | --- |
| FW-OPNSENSE | 2 Go, 20 Go de disque | https://192.0.2.1 | root |

> **Réseau partagé : aucun serveur DHCP.** OPNsense en active un à l’installation. Garder sa carte WAN débranchée tant qu’il n’est pas arrêté.

## Installer

1. Créer une VM avec **deux cartes réseau** : une vers le réseau privé (LAN), une vers l’extérieur (WAN).
2. Démarrer sur l’ISO, se connecter avec `installer`, mot de passe `opnsense`.
3. Choisir **Install (UFS)**, le disque, puis un mot de passe root. Redémarrer sans l’ISO.
4. Console, choix **1** : associer les cartes au WAN et au LAN.
5. Console, choix **2** : LAN `192.0.2.1`, masque `24`, **répondre** `n` **au serveur DHCP**. Puis régler le WAN.

## Arrêter le DHCP et vérifier

1. Depuis une machine du réseau privé, ouvrir `https://192.0.2.1`.
2. **Services > Dnsmasq DNS & DHCP > General** : décocher **Enable**, puis **Apply**.
3. **Services > Kea DHCP** : vérifier qu’il est désactivé.

Preuve, dans la console d’OPNsense, choix **8** (Shell) :

```bash
sockstat -4l | grep -E ":67 " || echo "aucun DHCP"
```

## Écrire les règles

**Firewall > Rules**, interface **LAN**. La première règle qui correspond gagne, donc l’ordre compte. Pour chacune : **+**, remplir, **Save**, puis **Apply** à la fin.

| Ordre | Action | Source | Destination | Port |
| --- | --- | --- | --- | --- |
| 1 | Pass | Poste d’administration | This Firewall | 443 |
| 2 | Block | LAN net | This Firewall | 443 et 22 |
| 3 | Pass | LAN net | LAN address | 53 (DNS) |
| 4 | Block | LAN net | Réseaux privés (alias) | Tous |
| 5 | Pass | LAN net | any | 80 et 443 |
| 6 | Block | LAN net | any | Tous |

L’alias « Réseaux privés » se crée dans **Firewall > Aliases** : type Network, avec `10.0.0.0/8`, `172.16.0.0/12` et `192.168.0.0/16`.

> **Règle 1 d’abord :** sans elle, l’accès à la page d’administration est perdu.

## Activer Suricata

1. **Services > Intrusion Detection > Administration**.
2. Onglet **Download** : cocher `ET open/emerging-attack_response`, `emerging-malware`, `emerging-scan` et `emerging-exploit`, puis **Enable selected** et **Download & Update Rules**.
3. Onglet **Settings** : cocher **Enabled**, interfaces **LAN** et **WAN**, laisser **IPS mode** décoché, puis **Apply**.

**Tester sans attaquer personne**, depuis un serveur du réseau privé. Ce site de test renvoie un texte qui ressemble à une attaque :

```bash
curl http://testmynids.org/uid/index.html
```

> **Résultat attendu :** dans l’onglet **Alerts**, une ligne `GPL ATTACK_RESPONSE id check returned root`.

> **Si ça bloque :** Suricata s’arrête : il manque de mémoire. Réduire le nombre de règles, ou donner 3 Go à la VM. Le mode **IPS** bloque le trafic : ne l’activer qu’après plusieurs jours d’observation.

---

[Toutes les fiches](README.md)
