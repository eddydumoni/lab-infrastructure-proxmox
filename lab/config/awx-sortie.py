from awx.main.models import *
j = Job.objects.filter(name=NOM).order_by("-id").first(); print('tache', j.id, j.name, j.status, j.job_explanation[:150])
print('\n'.join('projet '+x[:170] for x in j.result_stdout.split('\n') if 'msg' in x or 'fatal' in x or 'ok=' in x))
