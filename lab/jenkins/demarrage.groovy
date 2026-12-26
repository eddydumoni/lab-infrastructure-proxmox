// Relance les controles une minute apres chaque demarrage de Jenkins
['controle-services', 'controle-secrets'].each { jenkins.model.Jenkins.instance.getItem(it)?.scheduleBuild2(60) }
