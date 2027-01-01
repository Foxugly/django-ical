#!/usr/bin/env bash
#
# django-ical - server preparation, ONCE, as root (safe to re-run).
# The site has its own Unix user, without sudo (OPERATIONS.md §3.31):
#   /srv/ical/django-ical  code and venv, ical:ical 750 - unreadable for the other sites
# nginx (www-data) only reads the other folders below.
set -euo pipefail
umask 027
ROOT=/srv/ical
APP=$ROOT/django-ical
id ical >/dev/null 2>&1 || useradd --system --user-group --home-dir "$ROOT" --no-create-home --shell /usr/sbin/nologin ical
install -d -m 755 -o root -g root "$ROOT"
install -d -m 750 -o ical -g ical "$APP"
install -d -m 2750 -o ical -g www-data "$ROOT/media"
[ -d "$APP/.git" ] || sudo -u ical bash -c "umask 027; git clone --quiet https://github.com/Foxugly/django-ical.git $APP"
if [ ! -x "$APP/.venv/bin/python" ]; then
  sudo -u ical bash -c "umask 027; cd $APP && /usr/bin/python3.14 -m venv .venv \
    && .venv/bin/pip install --quiet --no-cache-dir --require-hashes --no-deps -r requirements.txt && .venv/bin/pip check"
fi
echo "[box-setup] $(id ical) ; $ROOT ready"
