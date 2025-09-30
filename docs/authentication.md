# Authentication Configuration

Configure users, groups, and access control with Authelia.

## TL;DR

```bash
# Add new user with hashed password
docker run --rm authelia/authelia:4.39 authelia crypto hash generate argon2 --password 'mypassword'
# Copy hash to data/authelia/config/users_database.yml
# Restart: task dev:down && task dev:up
```

## User Management

### Default Users

Two users are pre-configured:

```yaml
# data/authelia/config/users_database.yml
users:
  admin:
    displayname: 'Administrator'
    password: '$argon2id$v=19$m=65536,t=3,p=4$...' # admin123
    email: admin@local.dev
    groups:
      - admins
      - dev

  user:
    displayname: 'Test User'
    password: '$argon2id$v=19$m=65536,t=3,p=4$...' # user123
    email: user@local.dev
    groups:
      - users
      - dev
```

### Adding New Users

1. **Generate password hash:**

   ```bash
   docker run --rm authelia/authelia:4.39 authelia crypto hash generate argon2 --password 'newpassword'
   ```

2. **Add to users database:**

   ```bash
   # Edit data/authelia/config/users_database.yml
   vim data/authelia/config/users_database.yml
   ```

3. **Add user entry:**

   ```yaml
   newuser:
     displayname: 'New User'
     password: '$argon2id$v=19$m=65536,t=3,p=4$[GENERATED_HASH]'
     email: newuser@local.dev
     groups:
       - users
       - dev
   ```

4. **Restart Authelia:**

```bash
docker compose restart authelia
```

### Groups and Permissions

Groups define access levels:

- **`admins`** - Full access to all services
- **`dev`** - Development access (can access pgAdmin, test apps)
- **`users`** - Basic user access

## Access Control Rules

Configure in `data/authelia/config/configuration.yml`:

```yaml
access_control:
  default_policy: deny
  rules:
    # Public access
    - domain: auth.local.dev
      policy: bypass

    - domain: traefik.local.dev
      policy: bypass

    # Require authentication
    - domain: '*.local.dev'
      policy: one_factor
      subject:
        - 'group:admins'
        - 'group:dev'
        - 'group:users'
```

### Policy Types

- **`bypass`** - No authentication required
- **`one_factor`** - Username/password required
- **`two_factor`** - Username/password + TOTP required
- **`deny`** - Access denied

### Subject-Based Rules

Restrict by user or group:

```yaml
# Admin-only access
- domain: admin.local.dev
  policy: one_factor
  subject:
    - 'group:admins'

# Specific user access
- domain: personal.local.dev
  policy: one_factor
  subject:
    - 'user:john'
```

## Two-Factor Authentication (2FA)

Enable TOTP-based 2FA:

1. **User visits protected resource**
2. **Completes first login**
3. **Authelia prompts for 2FA setup**
4. **User scans QR code with authenticator app**
5. **Future logins require TOTP code**

### Supported Authenticator Apps

- Google Authenticator
- Authy
- Microsoft Authenticator
- 1Password
- Bitwarden

## Session Management

Sessions are stored in Redis with configurable timeouts:

```yaml
# data/authelia/config/configuration.yml
session:
  name: authelia_session
  expiration: 1h # Session expires after 1 hour
  inactivity: 5m # Session expires after 5 minutes inactivity
  remember_me: 1M # "Remember me" extends to 1 month
```

### Session Security

- Sessions encrypted with AES-256
- Secure cookies (HTTPS only)
- HttpOnly flags prevent JavaScript access
- SameSite protection against CSRF

## Password Security

Passwords use Argon2id hashing:

```yaml
# data/authelia/config/configuration.yml
authentication_backend:
  file:
    password:
      algorithm: argon2id
      iterations: 3
      salt_length: 16
      parallelism: 4
      memory: 65536
```

## Rate Limiting

Protection against brute force attacks:

```yaml
# data/authelia/config/configuration.yml
regulation:
  max_retries: 5 # Max failed attempts
  find_time: 2m # Time window for counting attempts
  ban_time: 5m # Ban duration after max attempts
```

## Troubleshooting Authentication

### Common Issues

1. **Can't login with correct credentials**

   ```bash
   # Check Authelia logs
   docker compose logs authelia

   # Verify user exists
   cat data/authelia/config/users_database.yml | grep username

   # Test password hash
   docker run --rm authelia/authelia:4.39 authelia crypto hash validate argon2 --password 'mypassword' --hash '$argon2id$...'
   ```

2. **Session expires immediately**

   ```bash
   # Check Redis connection
   docker compose logs redis

   # Verify session config
   docker compose logs authelia | grep session
   ```

3. **2FA not working**

   ```bash
   # Check TOTP issuer settings
   grep -A5 "totp:" data/authelia/config/configuration.yml

   # Verify time synchronization
   date
   ```

### Reset User Password

1. **Generate new hash:**

   ```bash
   docker run --rm authelia/authelia:4.39 authelia crypto hash generate argon2 --password 'newpassword'
   ```

2. **Update users database**
3. **Restart Authelia**

### Disable 2FA for User

2FA data is stored in PostgreSQL. To reset:

```sql
-- Connect to PostgreSQL
docker compose exec postgresdb psql -U postgres

-- View user 2FA devices
SELECT * FROM totp_configurations WHERE username = 'admin';

-- Remove 2FA for user
DELETE FROM totp_configurations WHERE username = 'admin';
```
