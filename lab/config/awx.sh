set -e; umask 077
cat > /tmp/dt.rb <<'R'
x=Project.find_by_full_path('lab/infrastructure')
x.deploy_tokens.where(name:'AWX').each{|t| t.update!(revoked:true)}
t=x.deploy_tokens.create!(name:'AWX',read_repository:true,expires_at:'2027-12-20T00:00:00Z',deploy_token_type: :project_type,project_id:x.id)
File.write('/tmp/.dt',t.username+"\n"+t.token,perm:0600)
R
chmod 644 /tmp/dt.rb; scp -pq /tmp/dt.rb root@192.0.2.30:/tmp/; ssh -n root@192.0.2.30 'gitlab-rails runner /tmp/dt.rb; cat /tmp/.dt; rm -f /tmp/.dt' > /tmp/.dt
python3 -c "import json;u,t=open('/tmp/.dt').read().split();json.dump({'git_user':u,'git_jeton':t,'cle':open('/root/.ssh/awx').read()},open('/tmp/.awx-s','w'))"; rm /tmp/.dt
K='kubectl -n awx exec -i deploy/awx-task -c awx-task --'
ssh root@192.0.2.40 "$K sh -c 'umask 077; cat > /tmp/awx-s.json'" < /tmp/.awx-s; rm /tmp/.awx-s
ssh root@192.0.2.40 "$K awx-manage shell" < <(echo "exec('''$(sed 's/\\/\\\\/g' /root/lab/config/awx.py)''')") 2>&1 | tail -15
ssh -n root@192.0.2.40 'kubectl -n awx scale deploy awx-operator-controller-manager --replicas=0'
