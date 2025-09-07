#!/bin/bash
set -e

mysql -uroot -p"$MYSQL_ROOT_PASSWORD" <<'EOSQL'
CREATE DATABASE IF NOT EXISTS mininbss1 CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
CREATE DATABASE IF NOT EXISTS mininbss2 CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
CREATE DATABASE IF NOT EXISTS mininbss3 CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
EOSQL

mysql -uroot -p"$MYSQL_ROOT_PASSWORD" <<EOSQL
CREATE USER IF NOT EXISTS 'usr1'@'%' IDENTIFIED BY '${USR_PASSWORD}';
CREATE USER IF NOT EXISTS 'usr2'@'%' IDENTIFIED BY '${USR_PASSWORD}';
CREATE USER IF NOT EXISTS 'usr3'@'%' IDENTIFIED BY '${USR_PASSWORD}';

GRANT ALL PRIVILEGES ON mininbss1.* TO 'usr1'@'%';
GRANT ALL PRIVILEGES ON mininbss2.* TO 'usr2'@'%';
GRANT ALL PRIVILEGES ON mininbss3.* TO 'usr3'@'%';
FLUSH PRIVILEGES;
EOSQL

apply() {
  local user="$1" pw="$2" db="$3" file="$4"
  if [ -f "$file" ]; then
    echo "==> Applying $(basename "$file") as ${user} on ${db}"
    mysql -u"${user}" -p"${pw}" "${db}" < "$file"
  else
    echo "!!> DDL not found: $file (skipping)"
  fi
}

apply "usr1" "${USR_PASSWORD}" "mininbss1" "/init/ddl/usr1.ddl"
apply "usr2" "${USR_PASSWORD}" "mininbss2" "/init/ddl/usr2.ddl"
apply "usr3" "${USR_PASSWORD}" "mininbss3" "/init/ddl/usr3.ddl"

echo "==> init-all done"
