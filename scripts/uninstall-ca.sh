#!/bin/bash

# Uninstall Local CA Certificate
set -e

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
CERTS_DIR="$PROJECT_ROOT/data/certs"
CA_CERT="$CERTS_DIR/ca-cert.pem"

echo "🗑️  Uninstalling Local Development CA Certificate..."

# Detect OS and uninstall accordingly
if [[ "$OSTYPE" == "linux-gnu"* ]]; then
    echo "📋 Linux detected. Removing CA certificate..."

    # For Ubuntu/Debian
    if command -v update-ca-certificates &> /dev/null; then
        if [[ -f "/usr/local/share/ca-certificates/local-dev-ca.crt" ]]; then
            sudo rm /usr/local/share/ca-certificates/local-dev-ca.crt
            sudo update-ca-certificates
            echo "✅ CA certificate removed from system"
        else
            echo "ℹ️  CA certificate not found in system store"
        fi
    fi

    # For Chrome on Linux - remove from NSS database
    if command -v certutil &> /dev/null; then
        certutil -d sql:$HOME/.pki/nssdb -D -n "Local Dev CA" 2>/dev/null || true
        echo "✅ CA certificate removed from Chrome (NSS database)"
    fi

elif [[ "$OSTYPE" == "darwin"* ]]; then
    echo "📋 macOS detected. Removing CA certificate..."

    # Find and remove the certificate from System keychain
    if security find-certificate -c "Local Dev CA" /Library/Keychains/System.keychain &>/dev/null; then
        sudo security delete-certificate -c "Local Dev CA" /Library/Keychains/System.keychain
        echo "✅ CA certificate removed from macOS System keychain"
    else
        echo "ℹ️  CA certificate not found in macOS System keychain"
    fi

else
    echo "⚠️  OS not detected. Please remove manually:"
    echo "   Chrome: Go to chrome://settings/certificates -> Authorities -> Find 'Local Dev CA' -> Remove"
fi

echo ""
echo "🌐 Manual Chrome Removal (if automatic didn't work):"
echo "1. Open Chrome and go to: chrome://settings/certificates"
echo "2. Click on 'Authorities' tab"
echo "3. Find 'Local Dev CA' or 'local-dev-ca'"
echo "4. Click the three dots menu and select 'Delete'"
echo "5. Confirm deletion"
echo ""
echo "🔄 After removal, restart Chrome"
echo ""
echo "ℹ️  Note: You may also want to remove the certificates from disk:"
echo "   rm -rf $CERTS_DIR/*.{pem,srl}"
