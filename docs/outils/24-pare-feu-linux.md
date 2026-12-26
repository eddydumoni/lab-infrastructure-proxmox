# Pare-feu nftables et SSH

**À quoi ça sert :** n’ouvrir que les ports utiles sur un serveur Linux et refuser les connexions par mot de passe.

| Serveur dans le lab | Mémoire libre | Page web | Compte |
| --- | --- | --- | --- |
| Tous les serveurs Linux | Aucune | Aucune | Aucun |

> **Garder la console de la VM ouverte** pendant cette fiche. En cas d’erreur, elle reste accessible.

## Connexion par clé seulement

Vérifier d’abord que la clé fonctionne ([fiche ansible](18-ansible.md)), **puis** :

```bash
cat > /etc/ssh/sshd_config.d/10-lab.conf <<'FIN'
PasswordAuthentication no
PermitRootLogin prohibit-password
MaxAuthTries 3
FIN
sshd -t && systemctl reload ssh
```

Ouvrir une **seconde** fenêtre SSH pour vérifier avant de fermer la première.

## Le pare-feu

Mettre l’adresse du poste et les ports des outils :

```bash
apt install -y nftables
cat > /etc/pare-feu.nft <<'FIN'
table inet lab
delete table inet lab
table inet lab {
  chain entree {
    type filter hook input priority filter; policy drop;
    ct state established,related accept
    iifname "lo" accept
    iifname { "docker0", "br-*" } accept
    ip protocol icmp accept
    ip saddr IP_DU_POSTE tcp dport 22 accept
    ip saddr IP_DU_POSTE tcp dport { 80, 443 } accept
  }
}
FIN
nft -c -f /etc/pare-feu.nft && echo 'Syntaxe correcte'
```

**L’activer avec un filet de sécurité :** il s’annule tout seul après 3 minutes.

```bash
systemd-run --unit=secours --on-active=180 nft delete table inet lab
nft -f /etc/pare-feu.nft
# ouvrir une nouvelle fenêtre SSH : si elle marche, annuler le secours :
systemctl stop secours.timer
```

**Le garder au redémarrage :**

```bash
cat > /etc/systemd/system/pare-feu.service <<'FIN'
[Unit]
Description=Pare-feu du serveur
Before=network.target
[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/sbin/nft -f /etc/pare-feu.nft
[Install]
WantedBy=multi-user.target
FIN
systemctl daemon-reload && systemctl enable pare-feu
```

> **Piège avec Docker :** les ports publiés par Docker contournent cette règle d’entrée. Pour les protéger, les publier sur `127.0.0.1` et passer par Nginx ([fiche nginx-https](15-nginx-https.md)), comme pour le coffre-fort.

---

[Toutes les fiches](README.md)
