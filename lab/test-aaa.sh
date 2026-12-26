. /root/secrets.env; systemctl is-active freeradius tac_plus-ng; ss -lntu | grep -E ':(49|1812|1813) ' | awk '{print $1,$5}'
echo "RADIUS bon mot de passe : $(radtest netadmin "$AAA_NETADMIN_PASSWORD" 192.0.2.20 0 "$RADIUS_SECRET" 2>&1 | grep -o 'Received Access-[A-Za-z]*')"
echo "RADIUS mauvais mot de passe : $(radtest netadmin faux 192.0.2.20 0 "$RADIUS_SECRET" 2>&1 | grep -o 'Received Access-[A-Za-z]*' | head -1)"
[ -d /opt/tactest ] || { apt-get install -yq python3-venv >/dev/null 2>&1; python3 -m venv /opt/tactest && /opt/tactest/bin/pip -q install tacacs_plus; }
/opt/tactest/bin/python - <<P
from tacacs_plus.client import TACACSClient
import socket
c=TACACSClient('192.0.2.20',49,'$TACACS_KEY',timeout=10,family=socket.AF_INET)
print('TACACS+ bon mot de passe :',c.authenticate('netadmin','$AAA_NETADMIN_PASSWORD').valid)
print('TACACS+ mauvais mot de passe :',c.authenticate('netadmin','faux').valid)
print('TACACS+ autorisation shell :',c.authorize('netadmin',arguments=[b'service=shell',b'cmd=']).valid)
P
