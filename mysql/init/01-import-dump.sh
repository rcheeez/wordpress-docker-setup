#!/bin/bash
if [ -f /tmp/db-dump/database-dump.sql ]; then
    echo "Importing database dump..."
    mysql -u root -p"$MYSQL_ROOT_PASSWORD" "$MYSQL_DATABASE" < /tmp/db-dump/database-dump.sql
    echo "Database dump imported successfully"
fi