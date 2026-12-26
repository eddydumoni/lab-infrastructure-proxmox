set -e; umask 077; cd /root/lab/jenkins; H=root@192.0.2.30
ssh -n $H 'mkdir -p /root/jk'; scp -q casc.yaml compte-vide.yaml plugins.txt $H:/root/jk/
ssh $H bash <<'S'
set -e; cd /root/jk; C=jenkins-jenkins-1; J='docker exec -i jenkins-jenkins-1 sh -c'; K='docker exec jenkins-jenkins-1 sh -c'
$K 'mkdir -p /var/jenkins_home/lab /var/jenkins_home/casc'
if ! $K 'test -s /var/jenkins_home/lab/gitlab-jeton'; then
cat > /tmp/dj.rb <<'R'
x=Project.find_by_full_path('lab/infrastructure'); x.deploy_tokens.where(name:'Jenkins').each{|t| t.update!(revoked:true)}
t=x.deploy_tokens.create!(name:'Jenkins',read_repository:true,expires_at:'2027-12-20T00:00:00Z',deploy_token_type: :project_type,project_id:x.id)
File.write('/tmp/.dj',t.username+"\n"+t.token,perm:0600)
R
chmod 644 /tmp/dj.rb; gitlab-rails runner /tmp/dj.rb </dev/null
head -1 /tmp/.dj | tr -d '\n' | $J 'cat > /var/jenkins_home/lab/gitlab-compte'; tail -1 /tmp/.dj | tr -d '\n' | $J 'cat > /var/jenkins_home/lab/gitlab-jeton'; rm -f /tmp/.dj; fi
$J 'cat > /var/jenkins_home/casc/10-lab.yaml' < casc.yaml
$J 'test -f /var/jenkins_home/casc/20-compte.yaml || cat > /var/jenkins_home/casc/20-compte.yaml' < compte-vide.yaml
$J 'cat > /tmp/p.txt; jenkins-plugin-cli -f /tmp/p.txt -d /var/jenkins_home/plugins 2>&1 | tail -2; ls /var/jenkins_home/plugins | wc -l; chmod 700 /var/jenkins_home/lab' < plugins.txt
sed -i 's#environment: .*#environment: {JAVA_OPTS: "-Xmx512m -Djenkins.install.runSetupWizard=false -Duser.timezone=Europe/Paris", CASC_JENKINS_CONFIG: /var/jenkins_home/casc}#' /opt/jenkins/compose.y*ml
$K 'rm -rf /var/jenkins_home/secrets/initialAdminPassword /var/jenkins_home/users/admin_* /var/jenkins_home/users/users.xml'
cd /opt/jenkins; docker compose up -d --force-recreate </dev/null 2>&1 | tail -1
S
