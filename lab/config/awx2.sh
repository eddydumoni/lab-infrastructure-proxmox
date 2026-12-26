# Relie AWX a NetBox et donne a GitLab le droit de lancer le seul modele "Deploiement application"
K='kubectl -n awx exec -i deploy/awx-task -c awx-task --'
python3 -c "import json;print(json.dumps({'netbox':open('/root/.netbox-jeton').read().strip()}))" | ssh root@192.0.2.40 "$K sh -c 'umask 077; cat > /tmp/awx-s.json'"
ssh root@192.0.2.40 "$K awx-manage shell" < <(echo "exec('''$(sed 's/\\/\\\\/g' /root/lab/config/awx2.py)''')") 2>&1 | grep -E 'tache|Error|error'
(umask 077; ssh -n root@192.0.2.40 "kubectl -n awx exec deploy/awx-task -c awx-task -- awx-manage create_oauth2_token --user gitlab-ci" 2>/dev/null | tail -1 > /tmp/.jawx)
wc -c < /tmp/.jawx
cat > /tmp/v.rb <<'R'
p=Project.find_by_full_path('lab/infrastructure'); v=p.variables.find_or_initialize_by(key:'AWX_JETON',environment_scope:'*')
v.assign_attributes(value:File.read('/tmp/.jawx').strip,masked:true,protected:true); puts v.save ? 'variable OK' : v.errors.full_messages
f='ansible/awx/inventaire_netbox.py'; b=p.repository.blob_at('main',f)
if b && b.mode!='100755'; r=Files::MultiService.new(p,User.find_by_username('root'),start_branch:'main',branch_name:'main',commit_message:'Rendre l inventaire NetBox executable',actions:[{action:'chmod',file_path:f,execute_filemode:true}]).execute; puts r[:status],r[:message]; end
R
scp -q /tmp/.jawx /tmp/v.rb root@192.0.2.30:/tmp/; rm /tmp/.jawx; ssh -n root@192.0.2.30 'chown git /tmp/.jawx; chmod 644 /tmp/v.rb; gitlab-rails runner /tmp/v.rb 2>&1 | tail -4; rm -f /tmp/.jawx /tmp/v.rb'
