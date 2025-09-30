# Getting Started

Complete setup guide for the ERP Lab Development Environment with Authelia authentication.

## TL;DR

```bash
./install-ca.sh && echo "127.0.0.1 auth.local.dev traefik.local.dev app.local.dev pgadmin.local.dev" | sudo tee -a /etc/hosts && task dev:up
```

Then visit: <https://auth.local.dev> (login: `admin/admin123`)

## Prerequisites

- **Docker & Docker Compose** - Container runtime
- **Task** - Task runner (`go install github.com/go-task/task/v3/cmd/task@latest`)
- **OpenSSL** - For certificate generation (usually pre-installed)

## Step-by-Step Setup

### 1. Install Trusted Certificates

The development environment requires HTTPS for security. Install the custom CA certificate:

```bash
# Generate certificates (already done)
./data/certs/create-ca.sh  # Only if certificates don't exist

# Install CA certificate system-wide
./install-ca.sh
```

**What this does:**

- Creates a local Certificate Authority (CA)
- Generates SSL certificates for `*.local.dev` domains
- Installs the CA certificate so browsers trust our certificates
- Eliminates "insecure connection" warnings

### 2. Configure DNS Resolution

Add local domains to your hosts file:

```bash
# Add all service domains
sudo bash -c 'echo "127.0.0.1 auth.local.dev traefik.local.dev app.local.dev pgadmin.local.dev" >> /etc/hosts'

# Verify addition
tail /etc/hosts
```

### 3. Start Services

```bash
# Start all services
task dev:up

# Check status
docker compose ps
```

**Services started:**

- PostgreSQL database on port 5432
- Redis session store
- Traefik reverse proxy on ports 80/443
- Authelia authentication server
- pgAdmin database interface
- Test application for authentication testing

### 4. Verify Installation

Test each service:

```bash
# Test Authelia (should show login page)
curl -s https://auth.local.dev | grep -o '<title>.*</title>'

# Test protected app (should redirect to login)
curl -I https://app.local.dev

# Check all containers are healthy
docker compose ps
```

### 5. First Login

1. **Open browser**: Navigate to <https://auth.local.dev>
2. **No certificate warnings!** (thanks to our CA setup)
3. **Login**: Use `admin` / `admin123` or `user` / `user123`
4. **Test protection**: Visit <https://app.local.dev> - you'll be redirected to login

## Service URLs

All services use trusted HTTPS certificates:

| Service      | URL                         | Description             |
| ------------ | --------------------------- | ----------------------- |
| **Authelia** | <https://auth.local.dev>    | Authentication portal   |
| **Test App** | <https://app.local.dev>     | Protected application   |
| **pgAdmin**  | <https://pgadmin.local.dev> | Database management     |
| **Traefik**  | <https://traefik.local.dev> | Reverse proxy dashboard |

## Default Credentials

### Authelia Users

- **Admin**: `admin` / `admin123` (groups: admins, dev)
- **User**: `user` / `user123` (groups: users, dev)

### pgAdmin

- **Email**: `postgres@local.com`
- **Password**: `postgres`

### PostgreSQL

- **Username**: `postgres`
- **Password**: `postgres`
- **Database**: `postgres`
- **Port**: `5432`

## Architecture Overview

```bash
Browser → Traefik (HTTPS) → Authelia → Protected Services
             ↓
        Custom CA Certificates (trusted)
             ↓
        PostgreSQL ← Redis (sessions)
```

## Next Steps

- [Authentication Configuration](authentication.md) - Add users, configure 2FA
- [Network Configuration](networking.md) - Custom domains, certificates
- [Service Configuration](configuration.md) - Customize services
- [Troubleshooting](troubleshooting.md) - Fix common issues
