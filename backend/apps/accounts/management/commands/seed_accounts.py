from django.core.management.base import BaseCommand
from django.contrib.auth import get_user_model

User = get_user_model()

TEST_USERS = [
    # username, email, password, role, is_staff, is_superuser
    ("buyer1",   "buyer1@example.com",   "buyer123",   "BUYER",   False, False),
    ("buyer2",   "buyer2@example.com",   "buyer123",   "BUYER",   False, False),
    ("agent1",   "agent1@example.com",   "agent123",   "AGENT",   False, False),
    ("agent2",   "agent2@example.com",   "agent123",   "AGENT",   False, False),
    ("owner1",   "owner1@example.com",   "owner123",   "OWNER",   False, False),
    ("support1", "support1@example.com", "support123", "SUPPORT", True,  False),
    ("admin1",   "admin1@example.com",   "admin123",   "ADMIN",   True,  True),
]

class Command(BaseCommand):
    help = "Create test accounts for all roles"

    def handle(self, *args, **options):
        created = []
        for username, email, password, role, is_staff, is_superuser in TEST_USERS:
            user, was_created = User.objects.get_or_create(
                username=username,
                defaults={"email": email, "role": role, "is_staff": is_staff, "is_superuser": is_superuser},
            )
            if was_created:
                user.set_password(password)
                user.save()
            else:
                # Ensure role/flags stay in sync if you rerun
                changed = False
                if getattr(user, "role", None) != role:
                    user.role = role; changed = True
                if user.is_staff != is_staff:
                    user.is_staff = is_staff; changed = True
                if user.is_superuser != is_superuser:
                    user.is_superuser = is_superuser; changed = True
                if changed:
                    user.save()
            created.append((user.username, user.role, user.is_staff, user.is_superuser))
        for u in created:
            self.stdout.write(self.style.SUCCESS(f"OK: {u}"))
        self.stdout.write(self.style.SUCCESS("Seed accounts complete."))