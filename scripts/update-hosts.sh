#!/bin/bash

# Check for root/sudo privileges
if [ "$(id -u)" -ne 0 ]; then
    echo "This script requires sudo privileges to modify /etc/hosts"
    echo "Please run with: sudo $0"
    exit 1
fi

# Get the directory where this script is located and load environment variables
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

# Load environment variables
if [ -f "$PROJECT_ROOT/.env" ]; then
    export $(grep -v '^#' "$PROJECT_ROOT/.env" | xargs)
fi

# Set default values if not provided
DOMAIN_AUTH=${DOMAIN_AUTH:-auth.local.dev}
DOMAIN_TRAEFIK=${DOMAIN_TRAEFIK:-traefik.local.dev}
DOMAIN_APP=${DOMAIN_APP:-app.local.dev}
DOMAIN_PGADMIN=${DOMAIN_PGADMIN:-pgadmin.local.dev}

DOMAINS="$DOMAIN_AUTH $DOMAIN_TRAEFIK $DOMAIN_APP $DOMAIN_PGADMIN"
HOSTS_FILE="/etc/hosts"

for domain in $DOMAINS; do
    if ! grep -q "127.0.0.1.*$domain" "$HOSTS_FILE"; then
        echo "Adding $domain to $HOSTS_FILE"
        echo "127.0.0.1 $domain" | tee -a "$HOSTS_FILE" > /dev/null
    else
        echo "$domain already exists in $HOSTS_FILE"
    fi
done
