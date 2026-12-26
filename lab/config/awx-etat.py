from awx.main.models import *
for u in ProjectUpdate.objects.order_by('-id')[:2]: print('projet', u.id, u.status)
for j in Job.objects.order_by('-id')[:4]: print('tache', j.id, j.name, j.status, j.finished)
