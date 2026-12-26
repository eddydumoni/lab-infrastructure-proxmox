# Oxidized

**À quoi ça sert :** garder l’historique des configurations du pare-feu et des serveurs, et montrer ce qui a changé.

| Serveur dans le lab | Mémoire | Page web |
| --- | --- | --- |
| BASTION01 | 100 à 200 Mo | Port 8888, adresse autorisée seulement |

## Installer

```bash
bash /root/lab/config/oxidized.sh
```

## Sécurité

- La clé SSH est limitée à une seule commande, la lecture de la configuration.
- Les mots de passe, clés et jetons sont remplacés par `[retire]` avant l’enregistrement.
- La page n’a pas d’authentification : le pare-feu ne l’ouvre qu’à ADMIN01 et à LibreNMS.

LibreNMS affiche le même historique dans l’onglet **Config** de chaque équipement.

> Un historique sans secrets n’est pas une sauvegarde. Pour restaurer : [sauvegarde](../04-sauvegarde.md).

---

[Toutes les fiches](README.md)
