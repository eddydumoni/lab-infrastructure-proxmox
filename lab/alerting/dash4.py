# Page d'accueil unique : etat, alertes, pare-feu, sauvegardes et liens
import json
p = 'alerting/dash/vue.json'; d = json.load(open(p)); ds = {'type': 'prometheus', 'uid': 'prometheus'}
P = [x for x in d['panels'] if x.get('id', 0) < 900]
if not any(x.get('id', 0) >= 900 for x in d['panels']):
    for x in P:
        x['gridPos']['y'] += 14
def st(i, t, e, x, w, m, good=1, unit='none'):
    f = {'unit': unit, 'mappings': [{'type': 'value', 'options': m}] if m else [], 'thresholds': {'mode': 'absolute', 'steps': [{'color': 'red' if good else 'green', 'value': None}, {'color': 'green' if good else 'red', 'value': 1}]}}
    return {'id': i, 'type': 'stat', 'title': t, 'datasource': ds, 'gridPos': {'x': x, 'y': 0, 'w': w, 'h': 5}, 'targets': [{'expr': e, 'refId': 'A', 'instant': True, 'datasource': ds}], 'fieldConfig': {'defaults': f, 'overrides': []}, 'options': {'colorMode': 'background', 'graphMode': 'none', 'reduceOptions': {'calcs': ['lastNotNull']}}}
ok = {'1': {'text': 'OK'}, '0': {'text': 'PROBLEME'}}
N = [st(901, 'Etat general', '(sum(ALERTS{alertstate="firing",severity="critical"}) or vector(0)) == bool 0', 0, 6, ok),
     st(902, 'Services en ligne', 'min(probe_success)', 6, 4, ok),
     st(903, 'Pare-feu et Suricata', 'min(lab_parefeu_service)', 10, 4, ok),
     st(904, 'Serveur DHCP interdit', 'lab_dhcp_detecte', 14, 5, {'0': {'text': 'AUCUN'}, '1': {'text': 'DETECTE'}}, 0),
     st(905, 'Restauration testee', 'lab_restauration_reussie', 19, 5, ok),
     {'id': 906, 'type': 'table', 'title': 'Alertes en cours', 'datasource': ds, 'gridPos': {'x': 0, 'y': 5, 'w': 15, 'h': 9},
      'targets': [{'expr': 'ALERTS{alertstate="firing"}', 'refId': 'A', 'instant': True, 'format': 'table', 'datasource': ds}],
      'fieldConfig': {'defaults': {'noValue': 'Aucune alerte'}, 'overrides': []},
      'transformations': [{'id': 'filterFieldsByName', 'options': {'include': {'names': ['alertname', 'severity', 'serveur', 'service']}}}, {'id': 'organize', 'options': {'renameByName': {'alertname': 'Alerte', 'severity': 'Gravite', 'serveur': 'Serveur', 'service': 'Service'}}}]},
     {'id': 907, 'type': 'dashlist', 'title': 'Tableaux du lab', 'gridPos': {'x': 15, 'y': 5, 'w': 9, 'h': 9}, 'options': {'showSearch': True, 'showStarred': False, 'showRecentlyViewed': False, 'showHeadings': False, 'maxItems': 12, 'query': '', 'tags': []}}]
d['panels'] = N + P; d['title'] = 'Lab - Accueil'; d['refresh'] = '1m'; d['version'] = d.get('version', 1) + 1
json.dump(d, open(p, 'w'), indent=1); print(len(d['panels']), 'panneaux')
