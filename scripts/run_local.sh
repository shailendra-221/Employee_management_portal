#!/usr/bin/env bash
# Run the portal on your laptop with SQLite (no Puppet, no MySQL needed).
set -euo pipefail
cd "$(dirname "$0")/../app"
[ -d .venv ] || python3 -m venv .venv
.venv/bin/pip install -q -r requirements.txt
export DJANGO_DEBUG=1 DJANGO_ADMIN_USER=admin DJANGO_ADMIN_PASSWORD="${DJANGO_ADMIN_PASSWORD:-Admin12345}"
.venv/bin/python manage.py migrate --noinput
.venv/bin/python manage.py ensure_admin
.venv/bin/python manage.py seed_demo
echo
echo "Open http://127.0.0.1:8000   login: admin / ${DJANGO_ADMIN_PASSWORD}"
.venv/bin/python manage.py runserver 0.0.0.0:8000
