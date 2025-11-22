from django.contrib.auth.models import AbstractUser
from django.db import models

class User(AbstractUser):
    class Role(models.TextChoices):
        GUEST = "GUEST", "Guest"              # not persisted; used mainly for UX
        BUYER = "BUYER", "Buyer/Renter"
        AGENT = "AGENT", "Agent/Broker"
        OWNER = "OWNER", "Owner/Landlord"
        SUPPORT = "SUPPORT", "Support/Moderator"
        ADMIN = "ADMIN", "Admin/Ops"

    role = models.CharField(max_length=16, choices=Role.choices, default=Role.BUYER)
    phone = models.CharField(max_length=20, blank=True)
    avatar = models.ImageField(upload_to="avatars/", blank=True, null=True)

    # Convenience helpers for permissions
    def is_agent(self): return self.role == self.Role.AGENT
    def is_owner(self): return self.role == self.Role.OWNER
    def is_support(self): return self.role == self.Role.SUPPORT
    def is_admin(self): return self.role == self.Role.ADMIN
