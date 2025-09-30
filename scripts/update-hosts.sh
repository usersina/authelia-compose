#!/bin/bash

# Check for root/sudo privileges
if [ "$(id -u)" -ne 0 ]; then
    echo "This script requires sudo privileges to modify /etc/hosts"
    echo "Please run with: sudo $0"
    exit 1
fi

DOMAINS="auth.local.dev traefik.local.dev app.local.dev pgadmin.local.dev"
HOSTS_FILE="/etc/hosts"

for domain in $DOMAINS; do
    if ! grep -q "127.0.0.1.*$domain" "$HOSTS_FILE"; then
        echo "Adding $domain to $HOSTS_FILE"
        echo "127.0.0.1 $domain" | tee -a "$HOSTS_FILE" > /dev/null
    else
        echo "$domain already exists in $HOSTS_FILE"
    fi
done
