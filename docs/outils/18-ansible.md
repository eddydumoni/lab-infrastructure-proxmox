# Ansible

**À quoi ça sert :** écrire une configuration une seule fois et l’appliquer à dix serveurs. Rien à installer sur eux : Ansible passe par SSH.

| Serveur dans le lab | Mémoire libre | Page web | Compte |
| --- | --- | --- | --- |
| ADMIN01 | 100 Mo | Aucune | Aucun |

## Installer

```bash
apt install -y ansible
ssh-keygen -t ed25519 -N '' -f /root/.ssh/id_ed25519      # la clé d’ADMIN01
```

Donner la clé publique au serveur à piloter. Afficher la clé ici :

```bash
cat /root/.ssh/id_ed25519.pub
```

Puis, **sur l’autre serveur**, en root, coller cette ligne à la place de `LA_CLE` :

```bash
mkdir -p -m 700 /root/.ssh
echo 'LA_CLE' >> /root/.ssh/authorized_keys
chmod 600 /root/.ssh/authorized_keys
```

## Écrire la liste des serveurs

```bash
mkdir -p /root/ansible && cd /root/ansible
cat > serveurs.yml <<'FIN'
all:
  hosts:
    essai:
      ansible_host: IP_DU_CLIENT
      ansible_user: root
      ansible_python_interpreter: /usr/bin/python3
FIN
```

## Vérifier

```bash
ansible -i serveurs.yml all -m ping
```

> **Résultat attendu :** `"ping": "pong"`. La première fois, répondre `yes` à la question sur l’empreinte.

## Premier playbook

```bash
cat > base.yml <<'FIN'
- hosts: all
  tasks:
    - name: Installer les outils de base
      apt:
        name: [curl, htop, fail2ban]
        update_cache: yes
    - name: Afficher un message à la connexion
      copy:
        dest: /etc/motd
        content: "Serveur géré par Ansible\n"
    - name: Démarrer fail2ban
      service:
        name: fail2ban
        state: started
        enabled: yes
FIN
ansible-playbook -i serveurs.yml base.yml --check      # simulation
```

```bash
ansible-playbook -i serveurs.yml base.yml              # pour de vrai
ansible-playbook -i serveurs.yml base.yml              # une seconde fois
```

> **Résultat attendu :** `failed=0`. La seconde fois, `changed=0` : Ansible ne refait pas ce qui est déjà bon.

> **La simulation peut échouer sur la dernière étape** si fail2ban n’est pas encore installé. C’est normal.

---

[Toutes les fiches](README.md)
