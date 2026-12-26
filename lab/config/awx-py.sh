# awx-py.sh fichier.py [NOM]
(echo "NOM='$2'"; cat $1; echo) | sed 's/^for \(.*\)$/for \1\n/' | ssh root@192.0.2.40 'kubectl -n awx exec -i deploy/awx-task -c awx-task -- awx-manage shell' 2>&1 | grep -E 'projet|tache|lancee|Error'
