F=/etc/unbound/unbound.conf.d/lab.conf
cat > $F <<'U'
server:
  interface: 192.0.2.5
  interface: 127.0.0.1
  access-control: 192.0.2.0/24 allow
  do-ip6: no
  local-zone: "lab.example." transparent
  local-zone: "2.0.192.in-addr.arpa." static
U
while read -r o noms; do set -- $noms; for n in $noms; do echo "  local-data: \"$n.lab.example. 3600 IN A 192.0.2.$o\"" >> $F; done; echo "  local-data-ptr: \"192.0.2.$o 3600 $1.lab.example\"" >> $F; done < /root/lab/noms.txt
printf 'forward-zone:\n  name: "."\n  forward-addr: 8.8.8.8\n  forward-addr: 1.1.1.1\n' >> $F
unbound-checkconf && systemctl restart unbound
