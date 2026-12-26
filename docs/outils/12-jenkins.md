# Jenkins

**À quoi ça sert :** exécuter des tâches automatiques : contrôles, constructions, tests, à heure fixe ou après un changement.

| Serveur dans le lab | Mémoire libre | Page web | Compte |
| --- | --- | --- | --- |
| DEVOPS01 | 800 Mo | http://IP_DU_SERVEUR:8081 | À créer |

## Installer

```bash
mkdir -p /opt/jenkins && cd /opt/jenkins
cat > compose.yml <<'FIN'
services:
  jenkins:
    image: jenkins/jenkins:lts-jdk21
    restart: unless-stopped
    environment:
      JAVA_OPTS: "-Xmx512m"
    ports:
      - "8081:8080"
    volumes:
      - donnees:/var/jenkins_home
volumes:
  donnees: {}
FIN
docker compose up -d
```

## Vérifier

```bash
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:8081/login
```

> **Résultat attendu :** `200` après une ou deux minutes.

## Première connexion

```bash
docker compose exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword
```

1. Ouvrir le site et coller ce mot de passe de déverrouillage.
2. Choisir **Installer les plugins suggérés**.
3. Créer le compte administrateur.

## Premier réglage : une tâche

1. **Nouvel item**, nom `bonjour`, type **Pipeline**.
2. Dans **Script**, coller le texte ci-dessous, puis **Enregistrer** et **Lancer un build**.

```bash
pipeline {
  agent any
  stages {
    stage('Test') {
      steps { sh 'date; curl -sI https://www.debian.org | head -1' }
    }
  }
}
```

> **Résultat attendu :** dans **Sortie console**, une ligne `200`, puis `Finished: SUCCESS`.

Pour la lancer toutes les 4 heures : **Configurer > Construire périodiquement**, et écrire `H */4 * * *`.

---

[Toutes les fiches](README.md)
