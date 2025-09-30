# Troubleshooting Guide

Common issues and solutions for the ERP Lab Development Environment.

## TL;DR

```bash
# Quick fixes
docker compose down && docker compose up -d  # Restart everything
docker compose logs SERVICE_NAME              # Check service logs
docker compose ps                             # Check service status
./scripts/install-ca.sh                               # Reinstall certificates
./scripts/uninstall-ca.sh                             # Remove CA certificate
```

## Certificate Issues

### "Your connection is not private" in browser

**Symptoms:**

- Browser shows SSL/TLS warnings
- Certificate authority invalid errors
- ERR_CERT_AUTHORITY_INVALID

**Solutions:**

1. **Reinstall CA certificate:**

   ```bash
   ./scripts/install-ca.sh
   ```

2. **Manual Chrome installation:**
   - Go to `chrome://settings/certificates`
   - Click "Authorities" tab
   - Import `data/certs/ca-cert.pem`
   - Check "Trust this certificate for identifying websites"
3. **Regenerate certificates:**

   ```bash
   rm data/certs/*.pem
   ./scripts/create-ca.sh
   ./scripts/install-ca.sh
   task dev:down && task dev:up
   ```

### Certificate expired

**Check expiration:**

```bash
openssl x509 -in data/certs/server-cert.pem -dates -noout
```

**Solution:**

```bash
# Regenerate certificates (valid for 1 year)
./scripts/create-ca.sh
./scripts/install-ca.sh
docker compose restart traefik
```

## Service Connection Issues

### "Could not resolve host" errors

**Symptoms:**

- `curl: (6) Could not resolve host: auth.local.dev`
- Browser can't reach `*.local.dev` domains

**Solutions:**

1. **Check hosts file:**

   ```bash
   grep local.dev /etc/hosts
   ```

2. **Add missing entries:**

   ```bash
   sudo bash -c 'echo "127.0.0.1 auth.local.dev traefik.local.dev app.local.dev pgadmin.local.dev" >> /etc/hosts'
   ```

3. **Verify DNS resolution:**

   ```bash
   nslookup auth.local.dev
   ```

### Services not accessible

**Check service status:**

```bash
docker compose ps
```

**Check service logs:**

```bash
docker compose logs traefik
docker compose logs authelia
```

**Test internal connectivity:**

```bash
docker compose exec traefik wget -qO- http://authelia:9091
```

## Authentication Issues

### Login fails with correct credentials

**Check Authelia logs:**

```bash
docker compose logs authelia | grep -i error
```

**Verify user exists:**

```bash
cat data/authelia/config/users_database.yml | grep -A5 username
```

**Test password hash:**

```bash
docker run --rm authelia/authelia:4.39 authelia crypto hash validate argon2 \
  --password 'your-password' \
  --hash '$argon2id$v=19$m=65536...'
```

### Session expires immediately

**Check Redis connection:**

```bash
docker compose logs redis
docker compose exec redis redis-cli -a redis_password_change_me ping
```

**Verify session configuration:**

```bash
docker compose logs authelia | grep session
```

### "middleware authelia@docker does not exist" error

**Symptoms:**

- Traefik logs show middleware errors
- Protected services not working

**Solution:**

```bash
# Wait for Authelia to fully start
docker compose logs authelia | grep "Startup complete"

# Restart Traefik after Authelia is ready
docker compose restart traefik
```

## Database Issues

### PostgreSQL connection refused

**Check PostgreSQL status:**

```bash
docker compose logs postgresdb
docker compose exec postgresdb pg_isready -U postgres
```

**Test connection:**

```bash
docker compose exec postgresdb psql -U postgres -c "SELECT 1;"
```

**Reset PostgreSQL data:**

```bash
docker compose down
docker volume rm erp-lab-dev-tools_pgmain-data
task dev:up
```

### pgAdmin login issues

**Default credentials:**

- Email: `postgres@local.com`
- Password: `postgres`

**Reset pgAdmin data:**

```bash
docker compose down
docker volume rm erp-lab-dev-tools_pgadmin-data
task dev:up
```

## Docker Issues

### Port already in use

**Symptoms:**

- `bind: address already in use`
- Services fail to start

**Find process using port:**

```bash
sudo lsof -i :80
sudo lsof -i :443
sudo lsof -i :5432
```

**Kill conflicting process:**

```bash
sudo kill -9 PID
```

### Container startup failures

**Check resource usage:**

```bash
docker system df
docker stats
```

**Clean up Docker:**

```bash
docker system prune -f
docker volume prune -f
```

### Volume permission issues

**Fix permissions:**

```bash
sudo chown -R $USER:$USER data/
sudo chmod -R 755 data/
```

## Traefik Routing Issues

### Service not found by Traefik

**Check service labels:**

```bash
docker compose config | grep -A20 labels
```

**Verify network connectivity:**

```bash
docker network ls
docker network inspect erp-lab-dev-tools_authelia-net
```

**Check Traefik configuration:**

```bash
# Access Traefik API
curl -s http://localhost:8080/api/http/routers | jq
```

### HTTPS redirect not working

**Check Traefik configuration:**

```bash
docker compose logs traefik | grep redirect
```

**Test HTTP to HTTPS redirect:**

```bash
curl -I http://auth.local.dev
# Should return 301/302 redirect to https://
```

## Performance Issues

### Slow startup times

**Check resource limits:**

```bash
docker stats
free -h
df -h
```

**Optimize Docker:**

```bash
# Increase Docker memory (Docker Desktop)
# Settings → Resources → Memory: 8GB+

# Optimize PostgreSQL
echo "shared_preload_libraries = 'pg_stat_statements'" >> data/postgres/postgresql.conf
```

### High memory usage

**Check container memory:**

```bash
docker stats --no-stream
```

**Optimize services:**

```bash
# Add memory limits to docker-compose.yml
deploy:
  resources:
    limits:
      memory: 512M
```

## Configuration Issues

### Invalid YAML configuration

**Validate YAML syntax:**

```bash
docker compose config
```

**Check Authelia configuration:**

```bash
docker run --rm -v $(pwd)/data/authelia/config:/config authelia/authelia:4.39 \
  authelia validate-config /config/configuration.yml
```

### Environment variable issues

**Check environment variables:**

```bash
docker compose exec authelia env | grep AUTHELIA
```

**Verify secrets:**

```bash
ls -la data/authelia/secrets/
cat data/authelia/secrets/JWT_SECRET
```

## Recovery Procedures

### Complete reset

```bash
# Stop all services
task dev:down

# Remove all volumes (DESTRUCTIVE!)
docker volume rm erp-lab-dev-tools_pgmain-data
docker volume rm erp-lab-dev-tools_pgadmin-data
docker volume rm erp-lab-dev-tools_redis-data

# Regenerate certificates
rm data/certs/*.pem
./scripts/create-ca.sh
./scripts/install-ca.sh

# Restart everything
task dev:up
```

### Backup before changes

```bash
# Backup configuration
tar -czf backup-$(date +%Y%m%d).tar.gz data/ docker-compose.yml Taskfile.yml

# Backup databases
docker compose exec postgresdb pg_dumpall -U postgres > postgres-backup.sql
docker compose exec redis redis-cli -a redis_password_change_me --rdb > redis-backup.rdb
```

### Restore from backup

```bash
# Restore configuration
tar -xzf backup-20231130.tar.gz

# Restore PostgreSQL
docker compose exec -T postgresdb psql -U postgres < postgres-backup.sql

# Restart services
task dev:down && task dev:up
```

## Getting Help

### Collect diagnostic information

```bash
# System information
docker --version
docker compose version
uname -a

# Service status
docker compose ps
docker compose logs --tail=50

# Network information
docker network ls
ss -tlnp | grep -E ':(80|443|5432|6379)'

# Certificate information
openssl x509 -in data/certs/server-cert.pem -text -noout
```

### Log analysis

```bash
# Real-time logs
docker compose logs -f

# Filter specific errors
docker compose logs authelia | grep -i error
docker compose logs traefik | grep -i "middleware.*not exist"

# Service-specific logs
docker compose logs --tail=100 SERVICE_NAME
```

### Common log patterns

**Successful startup:**

```bash
authelia-1  | Startup complete
traefik-1   | Configuration loaded
```

**Authentication success:**

```bash
authelia-1  | level=info msg="Successful 1FA authentication"
```

**Certificate loading:**

```bash
traefik-1   | level=info msg="TLS certificate loaded"
```
