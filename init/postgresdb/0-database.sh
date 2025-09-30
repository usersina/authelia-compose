#!/bin/bash
set -e

# Loop over DATABASES, which is a comma-separated list of database names
IFS=',' read -ra ADDITIONAL_INIT_DBS <<< "$DATABASES"
for DB_NAME in "${ADDITIONAL_INIT_DBS[@]}"; do
    echo "Creating database: $DB_NAME"
    psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
        CREATE DATABASE "$DB_NAME";
        GRANT ALL PRIVILEGES ON DATABASE "$DB_NAME" TO $POSTGRES_USER;
EOSQL
done
