# Roles : Prometheus = serveurs, services, sauvegardes ; Zabbix = Windows et prevision ; LibreNMS = reseau
import sys
p = sys.argv[1]; s = open(p).read()
if 'tableaux' not in s:
    s = s.replace('receivers:\n', '''  routes:
    - {matchers: ['alertname="Zabbix"', 'serveur=~"(?i)services.web.*"'], receiver: tableaux}
receivers:
  - name: tableaux
''', 1)
    s = s.rstrip('\n') + '''
  - {source_matchers: ['alertname=~"ServeurInjoignable|ServiceADArrete"'], target_matchers: ['alertname="Zabbix"'], equal: [serveur]}
  - {source_matchers: ['alertname="ServeurInjoignable"'], target_matchers: ['alertname="ServiceSystemdEnEchec"'], equal: [serveur]}
'''
    open(p, 'w').write(s)
print('routage OK')
