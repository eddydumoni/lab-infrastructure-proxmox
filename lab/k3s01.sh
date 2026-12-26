set -eu; export DEBIAN_FRONTEND=noninteractive LC_ALL=C.UTF-8; timedatectl set-timezone Europe/Paris || true
apt-get update -q; apt-get install -yq curl ca-certificates gnupg openssl jq
S=/root/secrets.env; touch $S; chmod 600 $S; gen(){ grep -q "^$1=" $S || echo "$1=$(openssl rand -hex ${2:-16})" >> $S; }
docker_install(){ command -v docker >/dev/null || curl -fsSL https://get.docker.com | sh; }
curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC='--disable traefik --write-kubeconfig-mode 600' sh -
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml; until kubectl get nodes 2>/dev/null | grep -q ' Ready'; do sleep 5; done
mkdir -p /opt/awx; cd /opt/awx
cat > kustomization.yaml <<'Y'
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
namespace: awx
resources: ["github.com/ansible/awx-operator/config/default?ref=2.19.1"]
images:
- {name: quay.io/ansible/awx-operator, newTag: 2.19.1}
- {name: gcr.io/kubebuilder/kube-rbac-proxy, newName: quay.io/brancz/kube-rbac-proxy, newTag: v0.18.1}
Y
cat > awx.yaml <<'Y'
apiVersion: awx.ansible.com/v1beta1
kind: AWX
metadata: {name: awx, namespace: awx}
spec:
  service_type: nodeport
  nodeport_port: 30080
  web_resource_requirements: {requests: {cpu: 50m, memory: 128Mi}}
  task_resource_requirements: {requests: {cpu: 50m, memory: 128Mi}}
  ee_resource_requirements: {requests: {cpu: 50m, memory: 64Mi}}
  postgres_resource_requirements: {requests: {cpu: 50m, memory: 64Mi}}
  postgres_storage_requirements: {requests: {storage: 5Gi}}
Y
kubectl create namespace awx --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -k .; kubectl wait --for=condition=Established crd/awxs.awx.ansible.com --timeout=120s; kubectl apply -f awx.yaml; echo INSTALL-OK
