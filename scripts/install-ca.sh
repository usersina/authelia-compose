#!/bin/bash

# Install Local CA Certificate for trusted HTTPS
set -e

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
CERTS_DIR="$PROJECT_ROOT/data/certs"
CA_CERT="$CERTS_DIR/ca-cert.pem"

# Load environment variables
if [ -f "$PROJECT_ROOT/.env" ]; then
    export $(grep -v '^#' "$PROJECT_ROOT/.env" | xargs)
fi

# Set default values if not provided
DOMAIN_AUTH=${DOMAIN_AUTH:-auth.local.dev}
DOMAIN_TRAEFIK=${DOMAIN_TRAEFIK:-traefik.local.dev}
DOMAIN_APP=${DOMAIN_APP:-app.local.dev}
DOMAIN_PGADMIN=${DOMAIN_PGADMIN:-pgadmin.local.dev}

echo "🔐 Installing Local Development CA Certificate..."
echo "📁 Looking for certificate at: $CA_CERT"

if [[ ! -f "$CA_CERT" ]]; then
    echo "❌ CA certificate not found at $CA_CERT"
    echo "Please run the certificate generation script first:"
    echo "   $PROJECT_ROOT/scripts/create-ca.sh"
    exit 1
fi

# Detect OS and install accordingly
if [[ "$OSTYPE" == "linux-gnu"* ]]; then
    echo "📋 Linux detected. Installing CA certificate..."

    # For Ubuntu/Debian
    if command -v update-ca-certificates &> /dev/null; then
        sudo cp "$CA_CERT" /usr/local/share/ca-certificates/local-dev-ca.crt
        sudo update-ca-certificates
        echo "✅ CA certificate installed system-wide for Linux"
    fi

    # For Chrome on Linux - copy to NSS database
    if command -v certutil &> /dev/null; then
        mkdir -p "$HOME/.pki/nssdb" 2>/dev/null || true
        certutil -d sql:$HOME/.pki/nssdb -A -t "CT,c,c" -n "Local Dev CA" -i "$CA_CERT" 2>/dev/null || true
        echo "✅ CA certificate installed for Chrome (NSS database)"
    fi

elif [[ "$OSTYPE" == "darwin"* ]]; then
    echo "📋 macOS detected. Installing CA certificate..."
    sudo security add-trusted-cert -d root -r trustRoot -k /Library/Keychains/System.keychain "$CA_CERT"
    echo "✅ CA certificate installed system-wide for macOS"

else
    echo "⚠️  OS not detected. Please install manually:"
    echo "   Chrome: Go to chrome://settings/certificates -> Authorities -> Import $CA_CERT"
fi

echo ""
echo "🌐 Manual Chrome Installation (if automatic didn't work):"
echo "1. Open Chrome and go to: chrome://settings/certificates"
echo "2. Click on 'Authorities' tab"
echo "3. Click 'Import' and select: $CA_CERT"
echo "4. Check 'Trust this certificate for identifying websites'"
echo "5. Click 'OK'"
echo ""
echo "🔄 After installation, restart Chrome and try: https://$DOMAIN_AUTH"
echo ""
echo "📋 Don't forget to add to /etc/hosts:"
echo "sudo bash -c 'echo \"127.0.0.1 $DOMAIN_AUTH $DOMAIN_TRAEFIK $DOMAIN_APP $DOMAIN_PGADMIN\" >> /etc/hosts'"
