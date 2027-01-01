# Deploy — ical.foxugly.com

Target: Ubuntu, install path `/srv/ical/django-ical/`, user `ical:ical`, stack nginx + gunicorn + systemd + Let's Encrypt.

The site has its own Unix user, `ical`, without sudo (OPERATIONS.md section 3.31). Uploads live in
`/srv/ical/media`, the only folder nginx can read.

## Fresh install

```bash
# 1) Code
# user, folders, clone, venv: read the script, then run it
curl -fsSL https://raw.githubusercontent.com/Foxugly/django-ical/main/deploy/box-setup.sh -o /root/ical-box-setup.sh
sudo bash /root/ical-box-setup.sh

# 2) SSM parameters under /ical/prod, then push to main: the deploy installs units and nginx

# 3) HTTPS (after DNS A record points to this server)
sudo certbot --nginx -d ical.foxugly.com --redirect --non-interactive --agree-tos -m <YOUR_EMAIL>

# 4) Verify
curl -i https://ical.foxugly.com/
```

## Update

Automatic: every push to `main` runs `.github/workflows/ci.yml` (tests, pip-audit, then OIDC -> SSM).
Root installs units / nginx from its own bare mirror `/var/lib/fleet-deploy/django-ical.git` at the
pushed SHA, then `deploy/ssm-deploy.sh` runs as `ical` (pip from the hash lock, migrate,
collectstatic) and root restarts `ical-gunicorn`. **Never `git pull` on the box for an
update** (OPERATIONS.md section 3.11).

## Rollback

DNS-level: revert the A record `ical.foxugly.com` to the old server IP. Effective in ≤ TTL minutes.

DB-level: prod is PostgreSQL now (weekly fleet backup to S3, OPERATIONS.md section 3.23).
