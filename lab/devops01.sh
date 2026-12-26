set -eu; export DEBIAN_FRONTEND=noninteractive LC_ALL=C.UTF-8; timedatectl set-timezone Europe/Paris || true
apt-get update -q; apt-get install -yq curl ca-certificates gnupg openssl jq
S=/root/secrets.env; touch $S; chmod 600 $S; gen(){ grep -q "^$1=" $S || echo "$1=$(openssl rand -hex ${2:-16})" >> $S; }
docker_install(){ command -v docker >/dev/null || curl -fsSL https://get.docker.com | sh; }
docker_install
mkdir -p /opt/jenkins; cat > /opt/jenkins/compose.yml <<'Y'
services:
  jenkins:
    image: jenkins/jenkins:lts-jdk21
    restart: unless-stopped
    environment: {JAVA_OPTS: "-Xmx512m"}
    ports: ["8081:8080"]
    volumes: ["home:/var/jenkins_home"]
volumes: {home: {}}
Y
cd /opt/jenkins; docker compose up -d; cd /root
curl -fsSL https://packages.gitlab.com/install/repositories/gitlab/gitlab-ce/script.deb.sh | bash
mkdir -p /etc/gitlab; [ -f /etc/gitlab/gitlab.rb ] || cat > /etc/gitlab/gitlab.rb <<'R'
external_url 'http://gitlab.lab.example'
puma['worker_processes'] = 0
sidekiq['concurrency'] = 5
prometheus_monitoring['enable'] = false
postgresql['shared_buffers'] = "128MB"
package['modify_kernel_parameters'] = false
R
apt-get install -yq gitlab-ce; echo INSTALL-OK
