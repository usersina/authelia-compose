# Service Configuration

Customize and configure all services in the development environment.

## TL;DR

```bash
# Common configurations
vim data/authelia/config/configuration.yml  # Authelia settings
vim docker-compose.yml                      # Service definitions
vim Taskfile.yml                           # Task commands

# Apply changes
task dev:down && task dev:up
```

## Authelia Configuration

Main configuration file: `data/authelia/config/configuration.yml`

### Core Settings

```yaml
# Theme and branding
theme: dark # or light

# Server settings
server:
  address: 'tcp://0.0.0.0:9091/'

# Logging
log:
  level: info # debug, info, warn, error
  format: text # or json
```

### Authentication Backend

```yaml
authentication_backend:
  password_reset:
    disable: false
  refresh_interval: 5m
  file:
    path: /config/users_database.yml
    password:
      algorithm: argon2id
      iterations: 3 # More iterations = more secure, slower
      salt_length: 16
      parallelism: 4 # CPU cores to use
      memory: 65536 # Memory in KB
```

### Session Configuration

```yaml
session:
  name: authelia_session
  secret: 'generated-secret-key'
  expiration: 1h # Session lifetime
  inactivity: 5m # Inactive timeout
  remember_me: 1M # "Remember me" duration
  cookies:
    - domain: local.dev
      authelia_url: https://auth.local.dev
      default_redirection_url: https://app.local.dev
```

### Storage Settings

```yaml
storage:
  encryption_key: 'generated-encryption-key'
  postgres:
    address: 'tcp://postgresdb:5432'
    database: postgres
    schema: public
    username: postgres
    password: 'postgres'
    timeout: 5s
```

## Docker Compose Configuration

### Environment Variables

Set via environment variables in `docker-compose.yml`:

```yaml
environment:
  # Authelia secrets
  AUTHELIA_JWT_SECRET: 'your-jwt-secret'
  AUTHELIA_SESSION_SECRET: 'your-session-secret'
  AUTHELIA_STORAGE_ENCRYPTION_KEY: 'your-encryption-key'
  AUTHELIA_STORAGE_POSTGRES_PASSWORD: 'postgres'

  # PostgreSQL
  POSTGRES_USER: postgres
  POSTGRES_PASSWORD: postgres
  POSTGRES_DB: postgres
  ADDITIONAL_INIT_DBS: database1,database2,database3

  # pgAdmin
  PGADMIN_DEFAULT_EMAIL: postgres@local.com
  PGADMIN_DEFAULT_PASSWORD: postgres
```

### Service Resources

Limit resource usage:

```yaml
services:
  authelia:
    deploy:
      resources:
        limits:
          memory: 512M
          cpus: '0.5'
        reservations:
          memory: 256M
          cpus: '0.25'
```

### Volume Configuration

Persistent data storage:

```yaml
volumes:
  # PostgreSQL data
  pgmain-data:
    driver: local
    driver_opts:
      type: none
      o: bind
      device: ./data/postgres

  # Redis data
  redis-data:
    driver: local
```

## Service-Specific Configuration

### PostgreSQL

Add initialization scripts to `init/postgresdb/`:

```sql
-- init/postgresdb/01-create-databases.sql
CREATE DATABASE app_development;
CREATE DATABASE app_test;
CREATE USER app_user WITH PASSWORD 'app_password';
GRANT ALL PRIVILEGES ON DATABASE app_development TO app_user;
```

### Redis

Configure Redis in `docker-compose.yml`:

```yaml
redis:
  command: redis-server --requirepass redis_password_change_me --maxmemory 256mb --maxmemory-policy allkeys-lru
```

### Traefik

Advanced Traefik configuration:

```yaml
traefik:
  command:
    - --api.dashboard=true
    - --api.insecure=false
    - --providers.docker=true
    - --providers.docker.exposedbydefault=false
    - --metrics.prometheus=true # Enable metrics
    - --tracing.jaeger=true # Enable tracing
    - --log.level=INFO
    - --accesslog=true
```

## Security Configuration

### Secrets Management

Generate new secrets:

```bash
# Generate all Authelia secrets
task authelia:gen-secrets

# Or manually
openssl rand -base64 32 | tr '/+=' '_-'
```

### TLS Configuration

Custom certificate settings in `data/certs/dynamic.yml`:

```yaml
tls:
  certificates:
    - certFile: /certs/server-cert.pem
      keyFile: /certs/server-key.pem
      stores:
        - default
  options:
    default:
      minVersion: 'VersionTLS12'
      cipherSuites:
        - 'TLS_ECDHE_RSA_WITH_AES_256_GCM_SHA384'
        - 'TLS_ECDHE_RSA_WITH_CHACHA20_POLY1305'
```

### Rate Limiting

Configure rate limiting per service:

```yaml
# In docker-compose.yml labels
- traefik.http.middlewares.rate-limit.ratelimit.burst=10
- traefik.http.middlewares.rate-limit.ratelimit.average=5
- traefik.http.routers.SERVICE.middlewares=rate-limit
```

## Development vs Production

### Development Settings

```yaml
# Authelia - development
log:
  level: debug
authentication_backend:
  password_reset:
    disable: false
notifier:
  disable_startup_check: true
  filesystem:
    filename: /config/notification.txt
```

### Production Considerations

```yaml
# Authelia - production
log:
  level: warn
  format: json
notifier:
  smtp:
    username: your-email@gmail.com
    password: your-app-password
    host: smtp.gmail.com
    port: 587
    sender: your-email@gmail.com
```

## Custom Services Integration

### Adding New Protected Service

1. **Add to docker-compose.yml:**

   ```yaml
   myapp:
     image: nginx:alpine
     labels:
       - traefik.enable=true
       - traefik.http.routers.myapp.rule=Host(`myapp.local.dev`)
       - traefik.http.routers.myapp.entrypoints=websecure
       - traefik.http.routers.myapp.tls=true
       - traefik.http.routers.myapp.middlewares=authelia@docker
     networks:
       - authelia-net
   ```

2. **Add access rule to Authelia:**

   ```yaml
   # data/authelia/config/configuration.yml
   access_control:
     rules:
       - domain: myapp.local.dev
         policy: one_factor
         subject:
           - 'group:dev'
   ```

3. **Update hosts file:**

   ```bash
   echo "127.0.0.1 myapp.local.dev" | sudo tee -a /etc/hosts
   ```

### Custom Authentication Headers

Forward user information to your app:

```yaml
# Traefik labels
- traefik.http.middlewares.authelia.forwardauth.authResponseHeaders=Remote-User,Remote-Groups,Remote-Name,Remote-Email
# Your app receives headers:
# Remote-User: admin
# Remote-Groups: admins,dev
# Remote-Name: Administrator
# Remote-Email: admin@local.dev
```

## Task Configuration

Customize tasks in `Taskfile.yml`:

```yaml
tasks:
  dev:logs:
    desc: View all service logs
    cmds:
      - docker compose logs -f {{.CLI_ARGS}}

  dev:shell:
    desc: Get shell in service
    cmds:
      - docker compose exec {{.CLI_ARGS}} /bin/sh

  authelia:reset-user:
    desc: Reset user password
    cmds:
      - docker run --rm authelia/authelia:4.39 authelia crypto hash generate argon2 --password {{.CLI_ARGS}}
```

## Monitoring and Observability

### Health Checks

Configure health checks for all services:

```yaml
services:
  myapp:
    healthcheck:
      test:
        [
          'CMD',
          'wget',
          '--quiet',
          '--tries=1',
          '--spider',
          'http://localhost/health',
        ]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 40s
```

### Metrics Collection

Enable Prometheus metrics:

```yaml
# Traefik metrics
traefik:
  command:
    - --metrics.prometheus=true
    - --metrics.prometheus.addEntryPointsLabels=true
    - --metrics.prometheus.addServicesLabels=true

# Custom metrics endpoint
labels:
  - traefik.http.routers.metrics.rule=Host(`metrics.local.dev`)
  - traefik.http.routers.metrics.service=prometheus@internal
```

## Backup Configuration

### Database Backups

```bash
# Backup PostgreSQL
docker compose exec postgresdb pg_dumpall -U postgres > backup.sql

# Restore PostgreSQL
docker compose exec -T postgresdb psql -U postgres < backup.sql
```

### Configuration Backups

```bash
# Backup all configuration
tar -czf backup-$(date +%Y%m%d).tar.gz data/ docker-compose.yml Taskfile.yml

# Restore configuration
tar -xzf backup-20231130.tar.gz
```
