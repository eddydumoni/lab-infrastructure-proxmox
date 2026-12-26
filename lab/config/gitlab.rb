require 'base64'; require 'json'
u=User.find_by_username('root'); org=Organizations::Organization.default_organization rescue nil; oid=org ? {organization_id: org.id} : {}
s=ApplicationSetting.current
{minimum_password_length: 12, default_project_visibility: 0, default_group_visibility: 0, default_snippet_visibility: 0, signup_enabled: false, session_expire_delay: 480, usage_ping_enabled: false, default_branch_name: 'main', gravatar_enabled: false, max_login_attempts: 5, failed_login_attempts_unlock_period_in_minutes: 15, restricted_visibility_levels: [20], can_create_group: false, first_day_of_week: 1, default_preferred_language: 'fr', housekeeping_enabled: true, password_authentication_enabled_for_git: true}.each{|k,v| begin; s.send("#{k}=",v); rescue NoMethodError; puts "absent #{k}"; end}
puts s.save ? 'reglages OK' : s.errors.full_messages.join(', ')
u.update(preferred_language: 'fr')
g=Group.find_by_full_path('lab'); unless g; r=Groups::CreateService.new(u,{name:'Lab',path:'lab',description:'Infrastructure du lab Proxmox',visibility_level:0}.merge(oid)).execute; g=r.respond_to?(:payload) ? r.payload[:group] : r; puts "groupe #{g.persisted?} #{g.errors.full_messages}"; end
d=JSON.parse(File.read('/tmp/depot.json'))
{'infrastructure'=>'Code Ansible, supervision, pare-feu','documentation'=>'Procedures et suivi du lab'}.each do |n,ds|
  p=Project.find_by_full_path("lab/#{n}")
  unless p; p=Projects::CreateService.new(u,{name:n.capitalize,path:n,namespace_id:g.id,description:ds,visibility_level:0,initialize_with_readme:n=='documentation'}.merge(oid)).execute; puts "projet #{n} #{p.persisted?} #{p.errors.full_messages}"; end
  next unless p.persisted?
  if n=='infrastructure'
    ex=p.repository.empty? ? [] : p.repository.ls_files('main')
    ac=d.map{|f,b| {action: ex.include?(f) ? 'update' : 'create', file_path: f, content: b, encoding: 'base64'}}
    r=Files::MultiService.new(p,u,start_branch:'main',branch_name:'main',commit_message: ex.empty? ? 'Premiere version du code du lab' : 'Mise a jour du code du lab',actions:ac).execute; puts "depot #{r[:status]} #{r[:message]}"
  end
  [['Securite','#dc143c'],['Supervision','#1f75cb'],['Reseau','#6699cc'],['Amelioration','#108548'],['Urgent','#c21e56']].each{|t,c| p.labels.find_by(title:t)||p.labels.create!(title:t,color:c)}
end
p=Project.find_by_full_path('lab/infrastructure')
m=p.milestones.find_by(title:'Mise en production')||p.milestones.create!(title:'Mise en production',description:'Fin de la mise en service du lab',due_date:Date.new(2027,1,31))
[['Copier les sauvegardes hors du Proxmox','Les copies sont sur le meme hote que les machines.','Urgent'],['Inclure SRV-AD01 dans les sauvegardes','Sauvegarde de l etat du systeme Active Directory.','Securite'],['Passer Suricata en mode blocage','Apres quelques jours d observation des fausses alertes.','Securite'],['Relier les outils a Active Directory','Une seule identite pour Grafana, GitLab, Zabbix et NetBox.','Amelioration'],['Tester une restauration complete','Verifier au moins une base et une configuration.','Urgent']].each{|t,b,l| next if p.issues.find_by(title:t); r=Issues::CreateService.new(container:p,current_user:u,params:{title:t,description:b,label_ids:[p.labels.find_by(title:l).id],milestone_id:m.id}).execute; puts "tache #{r[:status]}"}
