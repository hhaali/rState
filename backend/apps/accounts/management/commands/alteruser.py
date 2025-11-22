from django.core.management.base import BaseCommand
from django.contrib.auth import get_user_model

class Command(BaseCommand):
    help = 'Update password for a specific user'

    def add_arguments(self, parser):
        parser.add_argument('--username', type=str, required=True, help='Username of the account')
        parser.add_argument('--password', type=str, required=True, help='New password to set')

    def handle(self, *args, **options):
        User = get_user_model()
        username = options['username']
        password = options['password']

        try:
            user = User.objects.get(username=username)
            user.set_password(password)
            user.save()
            self.stdout.write(self.style.SUCCESS(f"Password updated for user '{username}'"))
        except User.DoesNotExist:
            self.stdout.write(self.style.ERROR(f"User '{username}' not found"))