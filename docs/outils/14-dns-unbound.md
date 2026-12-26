# Unbound, le DNS

**À quoi ça sert :** donner des noms aux serveurs. On tape `grafana.lab.example` au lieu d’une adresse.

| Serveur dans le lab | Mémoire libre | Page web | Compte |
| --- | --- | --- | --- |
| ADMIN01 | 50 Mo | Aucune | Aucun |

## Installer

Adapter les adresses. `IP_DU_SERVEUR` est celle du DNS, et la ligne `access-control` contient le réseau local :

```bash
apt install -y unbound dnsutils
cat > /etc/unbound/unbound.conf.d/lab.conf <<'FIN'
server:
  interface: 127.0.0.1
  interface: IP_DU_SERVEUR
  access-control: 192.0.2.0/24 allow
  local-zone: "lab.example." transparent
  local-data: "grafana.lab.example. 3600 IN A 192.0.2.60"
  local-data: "netbox.lab.example. 3600 IN A 192.0.2.60"
  local-data-ptr: "192.0.2.60 3600 grafana.lab.example"
forward-zone:
  name: "."
  forward-addr: 1.1.1.1
  forward-addr: 8.8.8.8
FIN
unbound-checkconf && systemctl restart unbound
```

## Vérifier

```bash
dig +short grafana.lab.example @IP_DU_SERVEUR     # nom local
dig +short debian.org @IP_DU_SERVEUR             # un nom d’internet
dig +short -x 192.0.2.60 @IP_DU_SERVEUR        # l’inverse : adresse vers nom
```

> **Résultat attendu :** une réponse à chaque ligne. `unbound-checkconf` doit dire `no errors`.

## L’utiliser

Sur un serveur Linux : mettre `nameserver IP_DU_SERVEUR` dans `/etc/resolv.conf`. Dans un conteneur Proxmox : menu **DNS**. Sous Windows : propriétés de la carte réseau, IPv4.

**Ajouter un nom :** ajouter une ligne `local-data`, puis relancer `unbound-checkconf && systemctl restart unbound`.

> **Si ça bloque :** « connection refused » : l’adresse `interface` est fausse. « REFUSED » : le réseau n’est pas dans `access-control`.

---

[Toutes les fiches](README.md)
