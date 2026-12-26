# OpenTofu et Terraform

**À quoi ça sert :** décrire une infrastructure dans un fichier, puis la créer ou la supprimer en une commande. Les deux outils utilisent presque les mêmes commandes.

| Serveur dans le lab | Mémoire libre | Page web | Compte |
| --- | --- | --- | --- |
| ADMIN01 | 200 Mo | Aucune | Aucun |

## Installer

```bash
curl -fsSL https://get.opentofu.org/install-opentofu.sh -o /tmp/tofu.sh
sh /tmp/tofu.sh --install-method deb
```

Terraform, en complément :

```bash
curl -fsSL https://apt.releases.hashicorp.com/gpg | gpg --dearmor -o /usr/share/keyrings/hashicorp.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp.gpg] https://apt.releases.hashicorp.com trixie main" > /etc/apt/sources.list.d/hashicorp.list
apt update && apt install -y terraform
```

## Vérifier avec un premier projet

Ce projet crée un simple fichier. Sans danger, il montre tout le cycle :

```bash
mkdir -p /root/tofu && cd /root/tofu
cat > main.tf <<'FIN'
terraform {
  required_providers {
    local = { source = "hashicorp/local" }
  }
}

resource "local_file" "bonjour" {
  filename = "/tmp/bonjour.txt"
  content  = "Cree par OpenTofu\n"
}
FIN
```

```bash
tofu init        # télécharge le nécessaire
tofu plan        # montre ce qui va changer, sans rien faire
tofu apply       # répondre yes
cat /tmp/bonjour.txt
tofu destroy     # tout supprimer, répondre yes
```

> **Résultat attendu :** `Apply complete! Resources: 1 added`. Avec Terraform, remplacer `tofu` par `terraform`.

---

[Toutes les fiches](README.md)
