from django.db import models
from django.conf import settings
from apps.listings.models import Property

class Viewing(models.Model):
    class Status(models.TextChoices):
        REQUESTED = "REQUESTED", "Requested"
        CONFIRMED = "CONFIRMED", "Confirmed"
        DECLINED = "DECLINED", "Declined"
        DONE = "DONE", "Done"

    property = models.ForeignKey(Property, on_delete=models.CASCADE, related_name="viewings")
    consumer = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="viewings")
    scheduled_at = models.DateTimeField()
    status = models.CharField(max_length=16, choices=Status.choices, default=Status.REQUESTED)
    note = models.TextField(blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    
