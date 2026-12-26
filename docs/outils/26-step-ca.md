# step-ca, l’autorité de certification

**À quoi ça sert :** délivrer les certificats HTTPS internes et les renouveler sans intervention.

| Serveur dans le lab | Mémoire | Port |
| --- | --- | --- |
| ADMIN01 | 30 Mo | 9443, réseau du lab seulement |

## Installer

```bash
bash /root/lab/config/step-ca.sh
```

Le [script](../../lab/config/step-ca.sh) crée une autorité **intermédiaire** signée par la racine existante. Les postes qui font déjà confiance à la racine n’ont rien à changer.

## Réglages

| Réglage | Valeur |
| --- | --- |
| Durée des certificats | 30 jours par défaut, 90 au maximum |
| Noms autorisés | `*.lab.example` et le réseau du lab |
| Renouvellement | Chaque nuit, dès qu’il reste moins de 30 jours |
| ACME | Activé |

## Vérifier

```bash
lab-certificat etat
lab-certificat renouveler 2160h     # force un renouvellement
step ca health --ca-url https://192.0.2.5:9443 --root /etc/nginx/pki/ca.crt
```

---

[Toutes les fiches](README.md)
