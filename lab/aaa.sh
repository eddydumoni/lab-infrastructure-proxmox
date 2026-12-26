set -eu; export DEBIAN_FRONTEND=noninteractive LC_ALL=C.UTF-8; timedatectl set-timezone Europe/Paris || true
apt-get update -q; apt-get install -yq curl ca-certificates gnupg openssl jq
S=/root/secrets.env; touch $S; chmod 600 $S; gen(){ grep -q "^$1=" $S || echo "$1=$(openssl rand -hex ${2:-16})" >> $S; }
docker_install(){ command -v docker >/dev/null || curl -fsSL https://get.docker.com | sh; }
gen RADIUS_SECRET 12; gen TACACS_KEY 12; gen AAA_NETADMIN_PASSWORD 12; . $S
apt-get install -yq freeradius freeradius-utils git build-essential perl libpcre2-dev libssl-dev zlib1g-dev libc-ares-dev
R=/etc/freeradius/3.0
grep -q 'client lab ' $R/clients.conf || printf 'client lab {\n ipaddr = 192.0.2.0/24\n secret = %s\n}\n' "$RADIUS_SECRET" >> $R/clients.conf
grep -q '^netadmin' $R/mods-config/files/authorize || sed -i "1i netadmin Cleartext-Password := \"$AAA_NETADMIN_PASSWORD\"\n\tService-Type = Administrative-User,\n\tCisco-AVPair = \"shell:priv-lvl=15\"\n" $R/mods-config/files/authorize
freeradius -XC > /root/radius-check.log; systemctl enable freeradius; systemctl restart freeradius
cd /usr/local/src; [ -d event-driven-servers ] || git clone -q --depth 1 https://github.com/MarcJHuber/event-driven-servers.git
cd event-driven-servers; ./configure tac_plus-ng; make -j2; make install
mkdir -p /var/log/tac_plus; H=$(openssl passwd -6 "$AAA_NETADMIN_PASSWORD")
cat > /usr/local/etc/tac_plus-ng.cfg <<C
#!/usr/local/sbin/tac_plus-ng
id = spawnd { listen = { port = 49 } spawn = { instances min = 1 instances max = 4 } background = no }
id = tac_plus-ng {
  log auth { destination = /var/log/tac_plus/auth.log }
  log autor { destination = /var/log/tac_plus/autor.log }
  log acct { destination = /var/log/tac_plus/acct.log }
  authentication log = auth
  authorization log = autor
  accounting log = acct
  host lab { address = 192.0.2.0/24 key = "$TACACS_KEY" }
  profile admins { script { if (service == shell) { if (cmd == "") set priv-lvl = 15 permit } } }
  group admins
  user netadmin { password login = crypt $H member = admins }
  ruleset { rule admins { script { if (member == admins) { profile = admins permit } } } }
}
C
chmod 600 /usr/local/etc/tac_plus-ng.cfg; /usr/local/sbin/tac_plus-ng -P /usr/local/etc/tac_plus-ng.cfg
printf '[Unit]\nDescription=TACACS+ (tac_plus-ng)\nAfter=network-online.target\n[Service]\nExecStart=/usr/local/sbin/tac_plus-ng -f /usr/local/etc/tac_plus-ng.cfg\nRestart=on-failure\n[Install]\nWantedBy=multi-user.target\n' > /etc/systemd/system/tac_plus-ng.service
systemctl daemon-reload; systemctl enable --now tac_plus-ng; echo INSTALL-OK
