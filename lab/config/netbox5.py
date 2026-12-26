from django.contrib.auth import get_user_model
from users.models import Token, ObjectPermission
from core.models import ObjectType
from django.conf import settings
import os
U = get_user_model(); u, _ = U.objects.get_or_create(username='svc-ansible')
u.set_unusable_password(); u.save()
p, _ = ObjectPermission.objects.get_or_create(name='Lecture inventaire', defaults={'actions': ['view'], 'enabled': True})
p.object_types.set(ObjectType.objects.filter(app_label__in=('virtualization', 'ipam', 'dcim'))); p.users.add(u)
Token.objects.filter(user=u).delete()
v = 2 if getattr(settings, 'API_TOKEN_PEPPERS', None) else 1
t = Token(user=u, version=v, write_enabled=False, description='Inventaire Ansible et AWX', allowed_ips=['::ffff:192.0.2.5/128', '::ffff:192.0.2.40/128']); t.save()
os.umask(0o077); open('/tmp/.jt', 'w').write(('nbt_%s.%s' % (t.key, t.token)) if v == 2 else t.token)
print('jeton version', v)
