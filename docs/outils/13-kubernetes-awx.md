# Kubernetes (K3s) et AWX

**À quoi ça sert :** Kubernetes fait tourner des applications et les relance si elles tombent. AWX est le site web qui lance Ansible, et il s’installe dans Kubernetes.

| Serveur dans le lab | Mémoire libre | Page web | Compte |
| --- | --- | --- | --- |
| K3S01 (une VM) | 1 Go, puis 4 Go avec AWX | http://IP_DU_SERVEUR:30080 | admin |

> **Une vraie machine virtuelle est nécessaire.** K3s fonctionne mal dans un conteneur Proxmox.

## Installer K3s

```bash
curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC='--disable traefik' sh -
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
```

```bash
kubectl get nodes
```

> **Résultat attendu :** le nom de la machine suivi de `Ready`, après une minute.

## Déployer une première application

```bash
cat > site.yaml <<'FIN'
apiVersion: apps/v1
kind: Deployment
metadata: {name: site}
spec:
  replicas: 2
  selector: {matchLabels: {app: site}}
  template:
    metadata: {labels: {app: site}}
    spec:
      containers:
        - name: web
          image: nginx:alpine
          ports: [{containerPort: 80}]
---
apiVersion: v1
kind: Service
metadata: {name: site}
spec:
  type: NodePort
  selector: {app: site}
  ports: [{port: 80, nodePort: 30088}]
FIN
kubectl apply -f site.yaml
```

```bash
kubectl get pods
curl -sI http://127.0.0.1:30088 | head -1      # HTTP/1.1 200 OK
kubectl delete pod -l app=site                # les supprimer : Kubernetes les recrée
kubectl get pods
```

Un **pod** est une copie de l’application. Un **Deployment** dit combien il en faut. Un **Service** ouvre un port.

## Installer AWX

```bash
apt install -y git
mkdir -p /opt/awx && cd /opt/awx
cat > kustomization.yaml <<'FIN'
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
namespace: awx
resources: ["github.com/ansible/awx-operator/config/default?ref=2.19.1"]
images:
  - {name: quay.io/ansible/awx-operator, newTag: 2.19.1}
  - {name: gcr.io/kubebuilder/kube-rbac-proxy, newName: quay.io/brancz/kube-rbac-proxy, newTag: v0.18.1}
FIN
cat > awx.yaml <<'FIN'
apiVersion: awx.ansible.com/v1beta1
kind: AWX
metadata: {name: awx, namespace: awx}
spec:
  service_type: nodeport
  nodeport_port: 30080
  web_resource_requirements: {requests: {cpu: 50m, memory: 128Mi}}
  task_resource_requirements: {requests: {cpu: 50m, memory: 128Mi}}
  ee_resource_requirements: {requests: {cpu: 50m, memory: 64Mi}}
FIN
kubectl create namespace awx
kubectl apply -k .
kubectl wait --for=condition=Established crd/awxs.awx.ansible.com --timeout=120s
kubectl apply -f awx.yaml
```

## Vérifier et se connecter

```bash
kubectl get pods -n awx -w       # Ctrl+C pour quitter ; compter 10 à 20 minutes
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:30080
kubectl get secret awx-admin-password -n awx -o jsonpath='{.data.password}' | base64 -d; echo
```

> **Résultat attendu :** `awx-web` et `awx-task` en `Running`, puis `200`, puis le mot de passe du compte `admin`.

## Premier réglage : lancer une tâche

1. **Inventaires > Ajouter** : nom `Serveurs`. Dans **Hôtes**, ajouter l’adresse d’un serveur.
2. **Identifiants > Ajouter** : type **Machine**, utilisateur `root`, coller la clé SSH **privée** créée pour Ansible ([fiche ansible](18-ansible.md)).
3. Revenir à l’inventaire, cocher l’hôte, **Exécuter une commande**, module `ping`.

> **Si ça bloque :** Un pod reste en `Pending` : il manque de mémoire ou de processeur. La cause est à la fin de `kubectl describe pod NOM -n awx`. `ImagePullBackOff` : problème d’accès à internet.

---

[Toutes les fiches](README.md)
