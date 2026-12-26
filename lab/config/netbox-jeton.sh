# Cree le jeton NetBox en lecture seule et le range sur ADMIN01 (droits 600)
bash /root/lab/config/nb.sh /root/lab/config/netbox5.py >/dev/null
(umask 077; ssh -n root@192.0.2.20 'docker exec supervision-netbox-1 sh -c "cat /tmp/.jt; rm /tmp/.jt"' > /root/.netbox-jeton)
/root/lab/ansible/awx/inventaire_netbox.py | grep -c ansible_host | sed 's/$/ serveurs lus dans NetBox/'
