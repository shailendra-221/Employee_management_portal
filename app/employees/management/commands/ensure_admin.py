import os
import sys

from django.contrib.auth import get_user_model
from django.core.management.base import BaseCommand


class Command(BaseCommand):
    help = "Create the first administrator (idempotent). --check only reports."

    def add_arguments(self, parser):
        parser.add_argument("--check", action="store_true",
                            help="Exit 0 if the admin exists, 1 if not (used by Puppet 'unless').")

    def handle(self, *args, **opts):
        User = get_user_model()
        name = os.environ.get("DJANGO_ADMIN_USER", "admin")
        exists = User.objects.filter(username=name).exists()
        if opts["check"]:
            sys.exit(0 if exists else 1)
        if exists:
            self.stdout.write(f"Admin '{name}' already exists.")
            return
        password = os.environ.get("DJANGO_ADMIN_PASSWORD", "")
        if not password:
            self.stderr.write("DJANGO_ADMIN_PASSWORD is empty.")
            sys.exit(1)
        User.objects.create_superuser(name, os.environ.get("DJANGO_ADMIN_EMAIL", ""), password)
        self.stdout.write(f"Admin '{name}' created.")
