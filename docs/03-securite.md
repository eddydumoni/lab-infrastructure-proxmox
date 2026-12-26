# Sécurité

## Mesures en place

| Domaine | Mesure |
| --- | --- |
| Réseau | Le lab ne joint aucune machine du réseau externe. Vers internet, seuls le web et l'heure passent |
| Pare-feu local | nftables sur chaque serveur Linux, refus par défaut, retour arrière automatique après 3 minutes |
| Administration | SSH par clé uniquement, depuis ADMIN01, le bastion et AWX |
| Bastion | Sessions enregistrées et conservées 30 jours |
| Accès web | Une adresse autorisée, HTTPS avec une autorité interne |
| Comptes | Mots de passe de 12 caractères minimum, verrouillage, comptes de service limités |
| Secrets | Créés sur chaque serveur à l'installation, jamais stockés dans le dépôt |
| Mises à jour | Automatiques et décalées sur Linux |
| Détection | Wazuh sur 8 machines, Suricata sur les deux interfaces du pare-feu |
| Conformité | Notes CIS relevées par Wazuh, contrôle quotidien par AWX |
| Code | Recherche de secrets oubliés à chaque envoi |

## Règles du pare-feu

La première règle qui correspond s'applique.

| Action | Source | Destination | Service |
| --- | --- | --- | --- |
| Autoriser | ADMIN01, bastion | Pare-feu | SSH, web |
| Bloquer | Réseau privé | Pare-feu | SSH, web |
| Autoriser | Réseau privé | Pare-feu | DNS, NTP, ping |
| Autoriser | SUPERVISION01 | Pare-feu | Mesures, SNMP |
| Bloquer | Réseau privé | Réseaux privés et externe | Tout |
| Autoriser | Réseau privé | Internet | HTTP, HTTPS, NTP |
| Autoriser | SRV-AD01 | Internet | DNS |
| Bloquer | Réseau privé | Toutes | Tout le reste |

## Limites avant une mise en production

- Un seul contrôleur de domaine et un seul hyperviseur.
- Pas de séparation en zones entre les serveurs.
- Suricata reste en détection.
- Les outils utilisent encore des comptes locaux.
- Les sauvegardes doivent être copiées sur un second site.

## Cadre légal

Les outils de test ne servent que sur des machines dont on est responsable, avec une autorisation écrite.
