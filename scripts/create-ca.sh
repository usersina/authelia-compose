#!/bin/bash

# Create Certificate Authority for local development
# This script creates a local CA and certificates that Chrome will trust

set -e

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
CERTS_DIR="$PROJECT_ROOT/data/certs"

# Load environment variables
if [ -f "$PROJECT_ROOT/.env" ]; then
    export $(grep -v '^#' "$PROJECT_ROOT/.env" | xargs)
fi

# Set default values if not provided
DOMAIN_BASE=${DOMAIN_BASE:-local.dev}
DOMAIN_AUTH=${DOMAIN_AUTH:-auth.local.dev}
DOMAIN_TRAEFIK=${DOMAIN_TRAEFIK:-traefik.local.dev}
DOMAIN_APP=${DOMAIN_APP:-app.local.dev}
DOMAIN_PGADMIN=${DOMAIN_PGADMIN:-pgadmin.local.dev}

# Create certs directory if it doesn't exist
mkdir -p "$CERTS_DIR"
cd "$CERTS_DIR"

echo "🔐 Creating Local Certificate Authority..."
echo "📁 Working in: $CERTS_DIR"

# 1. Generate CA private key
openssl genrsa -out ca-key.pem 4096

# 2. Generate CA certificate
openssl req -new -x509 -sha256 -days 3650 -key ca-key.pem -out ca-cert.pem \
    -subj "/C=US/ST=CA/L=Local/O=Local Dev/OU=Local Dev/CN=Local Dev CA"

echo "✅ CA created successfully!"

# 3. Create certificate configuration
cat > cert.conf <<EOF
[req]
default_bits = 2048
prompt = no
default_md = sha256
distinguished_name = dn
req_extensions = v3_req

[dn]
C=US
ST=CA
L=Local
O=Local Dev
OU=Local Dev
CN=*.$DOMAIN_BASE

[v3_req]
basicConstraints = CA:FALSE
keyUsage = nonRepudiation, digitalSignature, keyEncipherment
subjectAltName = @alt_names

[alt_names]
DNS.1 = *.$DOMAIN_BASE
DNS.2 = $DOMAIN_BASE
DNS.3 = $DOMAIN_AUTH
DNS.4 = $DOMAIN_TRAEFIK
DNS.5 = $DOMAIN_APP
DNS.6 = $DOMAIN_PGADMIN
EOF

# 4. Generate server private key
openssl genrsa -out server-key.pem 2048

# 5. Generate certificate signing request
openssl req -new -key server-key.pem -out server.csr -config cert.conf

# 6. Generate server certificate signed by CA
openssl x509 -req -in server.csr -CA ca-cert.pem -CAkey ca-key.pem \
    -CAcreateserial -out server-cert.pem -days 365 -extensions v3_req \
    -extfile cert.conf

# Clean up
rm server.csr cert.conf

echo "🎉 Certificates created successfully!"
echo ""
echo "📋 Next steps:"
echo "1. Install the CA certificate in your system:"
echo "   Linux (Ubuntu/Debian): sudo cp $CERTS_DIR/ca-cert.pem /usr/local/share/ca-certificates/local-dev-ca.crt && sudo update-ca-certificates"
echo "   macOS: sudo security add-trusted-cert -d root -r trustRoot -k /Library/Keychains/System.keychain $CERTS_DIR/ca-cert.pem"
echo "   Chrome: Go to chrome://settings/certificates -> Authorities -> Import $CERTS_DIR/ca-cert.pem"
echo ""
echo "2. Run the install script: $PROJECT_ROOT/scripts/install-ca.sh"
echo "3. Restart Docker Compose to use the new certificates"
echo ""
echo "Files created:"
ls -la *.pem
