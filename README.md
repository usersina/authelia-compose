# ERP Lab Development Tools

A complete local development environment with **Authelia authentication**, **Traefik reverse proxy**, and **PostgreSQL database** - all with trusted HTTPS certificates.

## TL;DR

```bash
# 1. Create the secrets and the CA certificate (one-time setup)
./scripts/create-ca.sh
task authelia:gen-secrets

# 2. Install CA certificate (one-time setup)
./scripts/install-ca.sh

# 3. Add to hosts file
./scripts/update-hosts.sh

# 4. Copy the environment example file
cp .env.example .env

# 5. Start services
task dev:up

# 6. Access services with trusted HTTPS
# - Authelia: https://auth.local.dev
# - Test App: https://app.local.dev (requires login)
# - pgAdmin: https://pgadmin.local.dev (requires login)
# - Traefik: https://traefik.local.dev
```

**Default Users**: `admin/admin123` or `user/user123`

## What's Included

- **🔒 Authelia 4.39** - Authentication & authorization server
- **🚦 Traefik v3.0** - Reverse proxy with automatic HTTPS
- **🐘 PostgreSQL 17** - Database with pgAdmin interface
- **🛠️ Redis 7** - Session storage
- **🧪 Test App** - Protected application for testing

## Quick Start

1. **Prerequisites**: Docker, Docker Compose, Task runner
2. **Setup certificates**: Run `./scripts/install-ca.sh` (one-time)
3. **Update hosts**: Add domains to `/etc/hosts`
4. **Start services**: `task dev:up`
5. **Access**: Visit <https://auth.local.dev>

## Documentation

- [📖 Getting Started](docs/getting-started.md) - Detailed setup guide
- [🔑 Authentication](docs/authentication.md) - User management & config
- [🌐 Networking](docs/networking.md) - Domains, certificates & routing
- [⚙️ Configuration](docs/configuration.md) - Service customization
- [🛠️ Troubleshooting](docs/troubleshooting.md) - Common issues & fixes

## Commands

```bash
task dev:up                # Start all services
task dev:down              # Stop all services
task authelia:gen-secrets  # Generate new Authelia secrets
./scripts/uninstall-ca.sh  # Remove CA certificate
```

All services run with **production-grade security** including encrypted sessions, rate limiting, and proper access controls.
