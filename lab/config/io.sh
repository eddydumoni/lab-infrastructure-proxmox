# Processus qui lisent et ecrivent le plus, mesure sur 25 secondes
T=/tmp/io; l(){ for p in /proc/[0-9]*; do [ -r $p/io ] && echo "${p#/proc/} $(awk '/^read_bytes|^write_bytes/{printf "%s ",$2}' $p/io) $(tr '\0' ' ' < $p/cmdline | cut -c1-60)"; done 2>/dev/null; }
l > $T.1; sleep 25; l > $T.2
awk 'NR==FNR{r[$1]=$2;w[$1]=$3;next} ($1 in r){a=($2-r[$1])/25e3;b=($3-w[$1])/25e3;if(a+b>20){n=$1;$1=$2=$3="";printf "%7d ko/s lus %7d ko/s ecrits %s\n",a,b,$0}}' $T.1 $T.2 | sort -k4 -rn | head -14
free -m | head -3; cat /proc/pressure/memory
