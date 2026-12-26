# Wazuh

**À quoi ça sert :** détecter les événements de sécurité sur les serveurs : connexions suspectes, fichiers modifiés, mauvais réglages.

| Serveur dans le lab | Mémoire libre | Page web | Compte |
| --- | --- | --- | --- |
| WAZUH01 | 4 Go, 30 Go de disque | https://IP_DU_SERVEUR | admin |

Wazuh s’installe **sans Docker**, avec son propre installateur, sur une machine qui ne sert qu’à lui.

## Installer le serveur

```bash
cd /root
curl -fsSO https://packages.wazuh.com/4.14/wazuh-install.sh
bash wazuh-install.sh -a -i
```

- `-a` installe les trois parties : le moteur, la base et le site.
- `-i` continue même si Debian 13 ou la mémoire ne correspondent pas aux recommandations.

> **Résultat attendu :** après 10 à 30 minutes, `Installation finished`, avec le compte `admin` et son mot de passe. **Le noter tout de suite.**

## Vérifier

```bash
systemctl is-active wazuh-manager wazuh-indexer wazuh-dashboard
curl -sk -L -o /dev/null -w '%{http_code}\n' https://127.0.0.1
# mot de passe perdu : le relire
tar -xOf /root/wazuh-install-files.tar wazuh-install-files/wazuh-passwords.txt | less
```

> **Résultat attendu :** trois fois `active`, puis `200`. Le navigateur signale le certificat : c’est normal, il est interne.

## Ajouter un agent Linux

**Sur le serveur à protéger :**

```bash
curl -fsSL https://packages.wazuh.com/key/GPG-KEY-WAZUH | gpg --dearmor -o /usr/share/keyrings/wazuh.gpg
echo 'deb [signed-by=/usr/share/keyrings/wazuh.gpg] https://packages.wazuh.com/4.x/apt/ stable main' > /etc/apt/sources.list.d/wazuh.list
apt update
WAZUH_MANAGER='IP_DU_SERVEUR' apt install -y wazuh-agent
systemctl daemon-reload && systemctl enable --now wazuh-agent
apt-mark hold wazuh-agent
```

> **Règle à retenir :** l’agent ne doit jamais être plus récent que le serveur. La dernière commande bloque sa mise à jour automatique.

**Sur le serveur Wazuh**, vérifier :

```bash
/var/ossec/bin/agent_control -l
```

> **Résultat attendu :** le nom du serveur suivi de `Active`.

## Ajouter un agent Windows

Dans PowerShell en administrateur. Prendre le même numéro de version que le serveur :

```powershell
Invoke-WebRequest https://packages.wazuh.com/4.x/windows/wazuh-agent-4.14.12-1.msi -OutFile $env:TEMP\wazuh.msi
Start-Process msiexec -Wait -ArgumentList "/i $env:TEMP\wazuh.msi /q WAZUH_MANAGER=IP_DU_SERVEUR"
Start-Service WazuhSvc
```

## Provoquer une détection sans danger

**Sur le serveur protégé**, créer puis supprimer un compte :

```bash
useradd essai-wazuh && sleep 5 && userdel essai-wazuh
```

**Sur le serveur Wazuh :**

```bash
grep -A3 -i 'new user\|user deleted\|group deleted' /var/ossec/logs/alerts/alerts.log | tail
```

Dans le site, ouvrir **Threat Hunting > Events** : les mêmes événements s’y trouvent.

> **Si ça bloque :** Agent « Never connected » : les ports TCP 1514 et 1515 sont fermés, ou l’adresse est fausse dans `/var/ossec/etc/ossec.conf`. Lire `/var/ossec/logs/ossec.log`. Installation échouée : la relancer avec `-a -i -o`, qui remplace la précédente.

---

[Toutes les fiches](README.md)
