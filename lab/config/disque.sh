# Moins d'ecritures synchrones : au pire, la derniere seconde est perdue en cas de coupure
Q="ALTER SYSTEM SET synchronous_commit=off"; R="ALTER SYSTEM SET checkpoint_timeout='15min'"; S="ALTER SYSTEM SET max_wal_size='2GB'"; T="SELECT pg_reload_conf()"; U="SHOW synchronous_commit"
ssh root@192.0.2.20 "docker exec -i supervision-postgres-1 sh -c 'psql -tA -U \"\${POSTGRES_USER:-postgres}\" postgres'" <<< "$Q; $R; $S; $T; $U;"
ssh root@192.0.2.20 bash <<'X'
docker exec supervision-mariadb-1 sh -c 'mariadb -uroot -p"$MARIADB_ROOT_PASSWORD$MYSQL_ROOT_PASSWORD" -Ne "SET GLOBAL innodb_flush_log_at_trx_commit=2; SELECT @@innodb_flush_log_at_trx_commit"' 2>&1 | tail -1
cd /opt/supervision; grep -q flush-log compose.yml || sed -i 's/"--innodb-file-per-table=1"/"--innodb-file-per-table=1","--innodb-flush-log-at-trx-commit=2"/' compose.yml; docker compose config -q && echo compose valide
X
ssh root@192.0.2.30 gitlab-psql -tA <<< "$Q; $R; $S; $T; $U;"
ssh root@192.0.2.40 "kubectl -n awx exec -i awx-postgres-15-0 -- sh -c 'psql -tA -U postgres 2>/dev/null || psql -tA -U awx'" <<< "$Q; $T; $U;"
