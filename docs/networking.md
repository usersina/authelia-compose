# Networking Configuration

Configure domains, certificates, and routing for the development environment.

## TL;DR

```bash
# Add new domain
echo "127.0.0.1 newapp.local.dev" | sudo tee -a /etc/hosts

# Certificates auto-work for *.local.dev
# Add Traefik labels to docker-compose.yml:
# - traefik.http.routers.newapp.rule=Host(`newapp.local.dev`)
# - traefik.http.routers.newapp.entrypoints=websecure
# - traefik.http.routers.newapp.tls=true
```

## Domain Structure

All services use the `.local.dev` domain pattern:

| Domain              | Service           | Access    |
| ------------------- | ----------------- | --------- |
| `auth.local.dev`    | Authelia          | Public    |
| `traefik.local.dev` | Traefik Dashboard | Public    |
| `app.local.dev`     | Test Application  | Protected |
| `pgadmin.local.dev` | pgAdmin           | Protected |

## SSL Certificates

### Custom Certificate Authority

The environment uses a custom CA for trusted certificates:

```bash
data/certs/
├── ca-cert.pem          # Certificate Authority certificate
├── ca-key.pem           # CA private key
├── server-cert.pem      # Wildcard certificate for *.local.dev
├── server-key.pem       # Server private key
└── dynamic.yml          # Traefik certificate configuration
```

### Certificate Details

- **Validity**: 1 year
- **Algorithm**: RSA 2048-bit
- **Domains**: `*.local.dev`, `local.dev`
- **SAN**: All service subdomains included

### Regenerating Certificates

```bash
# Delete existing certificates
rm -rf data/certs/*.pem

# Generate new ones
./scripts/create-ca.sh

# Reinstall CA certificate
./scripts/install-ca.sh

# Restart services
task dev:down && task dev:up
```

## Adding New Services

### 1. Update Hosts File

```bash
echo "127.0.0.1 newservice.local.dev" | sudo tee -a /etc/hosts
```

### 2. Configure Traefik Routing

Add labels to your service in `docker-compose.yml`:

```yaml
services:
  newservice:
    image: nginx:alpine
    labels:
      # Enable Traefik
      - traefik.enable=true

      # HTTPS routing
      - traefik.http.routers.newservice.rule=Host(`newservice.local.dev`)
      - traefik.http.routers.newservice.entrypoints=websecure
      - traefik.http.routers.newservice.tls=true

      # Optional: Require authentication
      - traefik.http.routers.newservice.middlewares=authelia@docker
    networks:
      - authelia-net
```

### 3. Configure Authelia Access

Add access rules to `data/authelia/config/configuration.yml`:

```yaml
access_control:
  rules:
    # Add new service rule
    - domain: newservice.local.dev
      policy: one_factor # or bypass, two_factor, deny
      subject:
        - 'group:users'
```

## Traefik Configuration

### Automatic Service Discovery

Traefik automatically discovers services with proper labels:

```yaml
# Required labels for HTTPS
labels:
  - traefik.enable=true
  - traefik.http.routers.SERVICE.rule=Host(`SERVICE.local.dev`)
  - traefik.http.routers.SERVICE.entrypoints=websecure
  - traefik.http.routers.SERVICE.tls=true
```

### Custom Port Mapping

For services not on port 80:

```yaml
labels:
  # Service runs on port 8080
  - traefik.http.services.SERVICE.loadbalancer.server.port=8080
```

### Multiple Domains

Route multiple domains to the same service:

```yaml
labels:
  - traefik.http.routers.SERVICE.rule=Host(`app.local.dev`) || Host(`dashboard.local.dev`)
```

## Network Architecture

```bash
Internet/Browser
       ↓
   Traefik Proxy (ports 80/443)
       ↓
   [Route based on domain]
       ↓
┌─────────────────────────────────┐
│  authelia-net (Docker network)  │
│  ┌─────────────┐ ┌─────────────┐│
│  │  Authelia   │ │   Redis     ││
│  │   :9091     │ │   :6379     ││
│  └─────────────┘ └─────────────┘│
└─────────────────────────────────┘
       ↓
┌─────────────────────────────────┐
│  postgres-net (Docker network)  │
│  ┌─────────────┐ ┌─────────────┐│
│  │ PostgreSQL  │ │  pgAdmin    ││
│  │   :5432     │ │    :80      ││
│  └─────────────┘ └─────────────┘│
└─────────────────────────────────┘
```

### Docker Networks

- **`authelia-net`**: Authelia, Redis, Traefik, protected services
- **`postgres-net`**: PostgreSQL, pgAdmin, services needing DB access

## Port Allocation

| Service    | Internal Port | External Port | Protocol           |
| ---------- | ------------- | ------------- | ------------------ |
| Traefik    | 80, 443       | 80, 443       | HTTP/HTTPS         |
| PostgreSQL | 5432          | 5432          | TCP                |
| Authelia   | 9091          | -             | HTTP (internal)    |
| Redis      | 6379          | -             | TCP (internal)     |
| pgAdmin    | 80            | -             | HTTP (via Traefik) |

## Firewall Configuration

For production deployments:

```bash
# Allow HTTP/HTTPS
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp

# Allow PostgreSQL (if external access needed)
sudo ufw allow 5432/tcp

# Block direct access to internal services
sudo ufw deny 9091/tcp  # Authelia
sudo ufw deny 6379/tcp  # Redis
```

## DNS Resolution Options

### Option 1: Hosts File (Current)

```bash
# /etc/hosts
127.0.0.1 auth.local.dev traefik.local.dev app.local.dev pgadmin.local.dev
```

### Option 2: Local DNS Server

```bash
# Install dnsmasq
sudo apt install dnsmasq

# Configure wildcard
echo "address=/.local.dev/127.0.0.1" | sudo tee -a /etc/dnsmasq.conf

# Restart
sudo systemctl restart dnsmasq
```

### Option 3: Browser Extension

Use extensions like "Local Domain Resolver" for automatic `*.local.dev` resolution.

## Troubleshooting Networking

### Certificate Issues

```bash
# Check certificate validity
openssl x509 -in data/certs/server-cert.pem -text -noout

# Verify CA installation
# Chrome: chrome://settings/certificates -> Authorities
# System: ls /usr/local/share/ca-certificates/
```

### Routing Issues

```bash
# Check Traefik routes
curl -s http://localhost:8080/api/http/routers | jq

# Test direct service access
docker compose exec traefik wget -qO- http://authelia:9091

# Check service discovery
docker compose logs traefik | grep "Adding route"
```

### DNS Resolution

```bash
# Test local resolution
nslookup auth.local.dev

# Check hosts file
grep local.dev /etc/hosts

# Test with curl
curl -I https://auth.local.dev
```
