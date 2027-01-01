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

# 2) Setup (apt deps, venv, .env, migrate, collectstatic, systemd, nginx)
sudo bash /srv/ical/django-ical/deploy/install.sh

# 3) HTTPS (after DNS A record points to this server)
sudo certbot --nginx -d ical.foxugly.com --redirect --non-interactive --agree-tos -m <YOUR_EMAIL>

# 4) Verify
curl -i https://ical.foxugly.com/
```

## Update

Automatic: every push to `main` runs `.github/workflows/ci.yml` (tests, pip-audit, then OIDC -> SSM).
Root installs units / nginx from its own bare mirror `/var/lib/fleet-deploy/django-ical.git` at the
pushed SHA, then `deploy/ssm-deploy.sh` runs as `ical` (pip from the hash lock, migrate,
collectstatic) and root restarts `ical-gunicorn`. **Never `git pull` or run `install.sh` on the box for an
update** (OPERATIONS.md section 3.11). `install.sh` is the original bring-up only.

## Import prod data (one-time, done)

The historical prod data (db.sqlite3 + media/) is filtered locally to remove webshell uploads, packaged into a tarball, then imported on the server.

```bash
# On your laptop (one-time)
python scripts/clean_import.py --src-dir <path-to-old-prod-backup> --dst-dir import-clean
tar czf import-clean.tar.gz -C import-clean .

# Copy to the EC2
scp import-clean.tar.gz ubuntu@<EC2_IP>:/tmp/

# On the EC2 — install the data (stops/restarts service, backs up existing db)
sudo bash /srv/ical/django-ical/deploy/import-data.sh /tmp/import-clean.tar.gz
```

## Rollback

DNS-level: revert the A record `ical.foxugly.com` to the old server IP. Effective in ≤ TTL minutes.

DB-level: prod is PostgreSQL now (weekly fleet backup to S3, OPERATIONS.md section 3.23). Historical: `import-data.sh` saved the previous `db.sqlite3` as `db.sqlite3.before-import-YYYYMMDD-HHMMSS` before overwriting. Restore with `mv` + `systemctl restart ical-gunicorn`.
