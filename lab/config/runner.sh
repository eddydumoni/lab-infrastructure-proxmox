set -e
cat > /tmp/r.rb <<'R'
u=User.find_by_username('root'); g=Group.find_by_full_path('lab')
r=Ci::Runner.find_by(description:'DEVOPS01 docker')
unless r
  x=::Ci::Runners::CreateRunnerService.new(user:u,params:{runner_type:'group_type',scope:g,description:'DEVOPS01 docker',run_untagged:true,maximum_timeout:1800}).execute
  r=x.respond_to?(:payload) ? x.payload[:runner] : x
end
File.write('/tmp/.jeton-runner',r.token,perm:0600)
puts r.persisted?
R
chmod 644 /tmp/r.rb; gitlab-rails runner /tmp/r.rb
mkdir -p /srv/gitlab-runner; docker rm -f gitlab-runner >/dev/null 2>&1 || true
cat > /srv/gitlab-runner/config.toml <<T
concurrent = 1
check_interval = 5
[[runners]]
  name = "DEVOPS01 docker"
  url = "http://192.0.2.30"
  clone_url = "http://192.0.2.30"
  token = "$(cat /tmp/.jeton-runner)"
  executor = "docker"
  [runners.docker]
    image = "python:3.13-alpine"
    memory = "384m"
    privileged = false
    pull_policy = "if-not-present"
    volumes = ["/cache"]
T
chmod 600 /srv/gitlab-runner/config.toml; rm /tmp/.jeton-runner
docker run -d --name gitlab-runner --restart unless-stopped --memory 160m -v /srv/gitlab-runner:/etc/gitlab-runner -v /var/run/docker.sock:/var/run/docker.sock gitlab/gitlab-runner:alpine | cut -c1-12
sleep 6; docker logs --tail 4 gitlab-runner 2>&1 | cut -c1-160
