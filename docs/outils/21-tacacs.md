# TACACS+

**À quoi ça sert :** comme RADIUS, mais conçu pour l’administration des équipements : il peut autoriser ou refuser chaque commande.

| Serveur dans le lab | Mémoire libre | Page web | Compte |
| --- | --- | --- | --- |
| SUPERVISION01 | 50 Mo | Aucune | netadmin (exemple) |

## Installer

Le lab utilise `tac_plus-ng`, à compiler. Compter 5 minutes :

```bash
apt install -y git build-essential perl libpcre2-dev libssl-dev zlib1g-dev libc-ares-dev
cd /usr/local/src
git clone --depth 1 https://github.com/MarcJHuber/event-driven-servers.git
cd event-driven-servers
./configure tac_plus-ng && make && make install
```

**Le réglage.** La clé et le mot de passe sont demandés, puis le mot de passe est rangé chiffré. Adapter le réseau :

```bash
read -rp 'Clé partagée : ' K; H=$(openssl passwd -6)
mkdir -p /var/log/tac_plus
cat > /usr/local/etc/tac_plus-ng.cfg <<FIN
#!/usr/local/sbin/tac_plus-ng
id = spawnd { listen = { port = 49 } spawn = { instances min = 1 instances max = 4 } background = no }
id = tac_plus-ng {
  log auth { destination = /var/log/tac_plus/auth.log }
  authentication log = auth
  host lab { address = 192.0.2.0/24 key = "$K" }
  profile admins { script { if (service == shell) { if (cmd == "") set priv-lvl = 15 permit } } }
  group admins
  user netadmin { password login = crypt $H member = admins }
  ruleset { rule admins { script { if (member == admins) { profile = admins permit } } } }
}
FIN
chmod 600 /usr/local/etc/tac_plus-ng.cfg; unset K H
/usr/local/sbin/tac_plus-ng -P /usr/local/etc/tac_plus-ng.cfg && echo 'Réglage correct'
```

**Le service**, pour qu’il démarre avec la machine :

```bash
cat > /etc/systemd/system/tac_plus-ng.service <<'FIN'
[Unit]
Description=TACACS+
After=network-online.target
[Service]
ExecStart=/usr/local/sbin/tac_plus-ng -f /usr/local/etc/tac_plus-ng.cfg
Restart=on-failure
[Install]
WantedBy=multi-user.target
FIN
systemctl daemon-reload && systemctl enable --now tac_plus-ng
```

## Vérifier

```bash
systemctl is-active tac_plus-ng && ss -lnt | grep ':49 '
apt install -y python3-venv && python3 -m venv /opt/tactest && /opt/tactest/bin/pip install -q tacacs_plus
/opt/tactest/bin/tacacs_client -H IP_DU_SERVEUR -u netadmin -k CLE_PARTAGEE authenticate
```

> **Résultat attendu :** `active`, le port 49 ouvert, puis `status: PASS` après avoir tapé le mot de passe.

## Côté équipement Cisco

```bash
aaa new-model
tacacs server LAB
 address ipv4 IP_DU_SERVEUR
 key CLE_PARTAGEE
aaa authentication login default group tacacs+ local
aaa authorization exec default group tacacs+ local
aaa accounting commands 15 default start-stop group tacacs+
```

---

[Toutes les fiches](README.md)
