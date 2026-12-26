sleep 5; cd /root; gitlab-rails runner 'ApplicationSetting.current.update(signup_enabled: false); puts "inscription ouverte : #{ApplicationSetting.last.signup_enabled}"'
