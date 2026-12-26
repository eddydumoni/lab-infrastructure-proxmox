# FreeRADIUS

**À quoi ça sert :** vérifier un nom et un mot de passe pour un équipement réseau ou un Wi-Fi d’entreprise.

| Serveur dans le lab | Mémoire libre | Page web | Compte |
| --- | --- | --- | --- |
| SUPERVISION01 | 50 Mo | Aucune | netadmin (exemple) |

## Installer

Deux secrets différents : `SECRET_PARTAGE` est connu du switch et du serveur, `MOT_DE_PASSE` est celui de la personne. Remplacer aussi le réseau :

```bash
apt install -y freeradius freeradius-utils
cd /etc/freeradius/3.0
cat >> clients.conf <<'FIN'
client lab {
  ipaddr = 192.0.2.0/24
  secret = SECRET_PARTAGE
}
FIN
sed -i '1i netadmin Cleartext-Password := "MOT_DE_PASSE"\n\tService-Type = Administrative-User,\n\tCisco-AVPair = "shell:priv-lvl=15"\n' mods-config/files/authorize
freeradius -XC | tail -1
systemctl enable freeradius && systemctl restart freeradius
```

## Vérifier

```bash
radtest netadmin MOT_DE_PASSE IP_DU_SERVEUR 0 SECRET_PARTAGE
radtest netadmin faux IP_DU_SERVEUR 0 SECRET_PARTAGE
```

> **Résultat attendu :** `Configuration appears to be OK`, puis `Access-Accept` pour le premier test et `Access-Reject` pour le second.

## Côté équipement Cisco

```bash
aaa new-model
radius server LAB
 address ipv4 IP_DU_SERVEUR auth-port 1812 acct-port 1813
 key SECRET_PARTAGE
aaa authentication login default group radius local
aaa authorization exec default group radius local
```

> **Garder un compte local** sur l’équipement et une session ouverte pendant l’essai. Sinon, une erreur bloque l’accès.

> **Si ça bloque :** Aucune réponse : arrêter le service avec `systemctl stop freeradius`, lancer `freeradius -X` et refaire le test. La cause s’affiche en direct.

---

[Toutes les fiches](README.md)
