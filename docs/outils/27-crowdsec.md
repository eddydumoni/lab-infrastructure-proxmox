# CrowdSec

**À quoi ça sert :** lire les journaux, repérer une adresse qui insiste et la bloquer sur les deux points d’entrée.

| Serveur dans le lab | Rôle |
| --- | --- |
| ADMIN01 | Décisions, journaux SSH et Nginx, blocage |
| BASTION01 | Journaux SSH et Guacamole, blocage |

## Installer

```bash
bash /root/lab/config/crowdsec-paquets.sh
ssh root@192.0.2.15 'bash -s' < /root/lab/config/crowdsec-paquets.sh
bash /root/lab/config/crowdsec.sh
```

## Choix de configuration

- **Liste blanche d’origine retirée.** Elle ignore toutes les adresses privées, donc tout le lab.
- **Machines de confiance signalées, jamais bloquées.** Le relais Nginx et le poste d’administration en font partie.
- **Blocage progressif :** 4 h, puis 8 h, 12 h.
- **Aucun partage** avec la plateforme centrale.
- **Analyseur local pour Guacamole 1.6 :** son journal ne contient pas de date complète, l’analyseur public ne le reconnaît pas.

> **Mémoire :** une limite systemd de 180 Mo provoquait des relectures continues du disque. Elle est à 420 Mo, pour environ 75 Mo utilisés.

## Tester sans attaque

```bash
test-crowdsec
```

Le [script](../../lab/outils/test-crowdsec) écrit de fausses lignes de journal avec une adresse de documentation, montre le blocage, puis le retire.

---

[Toutes les fiches](README.md)
