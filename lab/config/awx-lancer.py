from awx.main.models import *
j = JobTemplate.objects.get(name=NOM).create_unified_job(); j.signal_start(); print('lancee', j.id)
