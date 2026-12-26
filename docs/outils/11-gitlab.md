# GitLab

**À quoi ça sert :** garder le code et son historique, travailler à plusieurs, lancer des tests automatiques.

| Serveur dans le lab | Mémoire libre | Page web | Compte |
| --- | --- | --- | --- |
| DEVOPS01 | 4 Go au minimum | http://IP_DU_SERVEUR | root |

## Installer

GitLab s’installe comme un paquet Debian. Écrire les réglages **avant**, pour qu’il consomme moins :

```bash
mkdir -p /etc/gitlab
cat > /etc/gitlab/gitlab.rb <<'FIN'
external_url 'http://IP_DU_SERVEUR'
puma['worker_processes'] = 0
sidekiq['concurrency'] = 5
prometheus_monitoring['enable'] = false
postgresql['shared_buffers'] = "128MB"
FIN
nano /etc/gitlab/gitlab.rb        # remplacer IP_DU_SERVEUR, puis Ctrl+O, Entrée, Ctrl+X
```

```bash
curl -fsSL https://packages.gitlab.com/install/repositories/gitlab/gitlab-ce/script.deb.sh | bash
apt install -y gitlab-ce
```

> **Dans un conteneur Proxmox (CT)**, ajouter cette ligne au fichier : `package['modify_kernel_parameters'] = false`. Sinon l’installation s’arrête sur une erreur.

Après chaque changement dans `gitlab.rb` :

```bash
gitlab-ctl reconfigure
```

## Vérifier

```bash
gitlab-ctl status
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1/users/sign_in
```

> **Résultat attendu :** des lignes qui commencent par `run:`, puis `200`. L’erreur `502` est normale pendant les premières minutes.

## Première connexion

```bash
grep '^Password:' /etc/gitlab/initial_root_password      # fichier effacé après 24 h
gitlab-rake 'gitlab:password:reset[root]'                # pour choisir un nouveau mot de passe
```

1. Se connecter avec `root`.
2. **Admin > Paramètres > Général > Restrictions d’inscription** : décocher l’inscription libre.

## Premier réglage : un projet et un test automatique

**a) Le projet :** **Nouveau projet > Projet vide**, nom `essai`, cocher « Initialiser avec un README ».

**b) L’exécuteur**, qui lance les tests. Dans le projet : **Paramètres > CI/CD > Runners > Nouveau runner de projet**, cocher **Exécuter les jobs sans étiquette**, créer, puis copier le jeton `glrt-...`. Docker doit être installé ([fiche docker](03-docker.md)) :

```bash
read -rsp 'Jeton glrt : ' J; echo
docker run --rm -v /srv/gitlab-runner:/etc/gitlab-runner gitlab/gitlab-runner:alpine register --non-interactive --url http://IP_DU_SERVEUR --token "$J" --executor docker --docker-image alpine:latest
unset J
docker run -d --name gitlab-runner --restart unless-stopped -v /srv/gitlab-runner:/etc/gitlab-runner -v /var/run/docker.sock:/var/run/docker.sock gitlab/gitlab-runner:alpine
```

**c) Le test :** créer dans le projet un fichier `.gitlab-ci.yml` :

```bash
verifier:
  script:
    - echo "Bonjour depuis GitLab"
    - test -f README.md
```

> **Résultat attendu :** dans **Compilation > Pipelines**, une pastille verte « Réussi ».

> **Si ça bloque :** Page 502 pendant plus de 10 minutes : mémoire insuffisante, vérifier avec `free -m`. Lire les erreurs : `gitlab-ctl tail`. Pipeline « bloqué » : l’exécuteur n’est pas en ligne, `docker logs gitlab-runner`.

---

[Toutes les fiches](README.md)
