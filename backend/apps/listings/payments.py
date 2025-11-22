# ownership + payments.py
from django.db import models
from django.conf import settings
from .models import Property

class PropertyOwnership(models.Model):
    """
    Links a user to a property; used for buyers (installments) or owners.
    """
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE)
    property = models.ForeignKey(Property, on_delete=models.CASCADE)
    role = models.CharField(max_length=16, choices=[("buyer","Buyer"),("owner","Owner")])
    start_date = models.DateField(auto_now_add=True)

class PaymentPlan(models.Model):
    """
    A plan per owned property. Includes maintenance deposit if applicable.
    """
    ownership = models.OneToOneField(PropertyOwnership, on_delete=models.CASCADE, related_name="payment_plan")
    principal_amount = models.DecimalField(max_digits=14, decimal_places=2)
    maintenance_deposit = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    frequency = models.CharField(max_length=10, choices=[("monthly","Monthly"),("quarterly","Quarterly"),("yearly","Yearly")])
    num_installments = models.PositiveIntegerField()
    first_due_on = models.DateField()

    def __str__(self): return f"{self.ownership.user} → {self.ownership.property} ({self.frequency})"

class Installment(models.Model):
    plan = models.ForeignKey(PaymentPlan, on_delete=models.CASCADE, related_name="installments")
    due_on = models.DateField()
    amount = models.DecimalField(max_digits=12, decimal_places=2)
    is_maintenance = models.BooleanField(default=False)  # for maintenance deposit split if needed
    paid_on = models.DateField(null=True, blank=True)
    payment_ref = models.CharField(max_length=64, blank=True)

class NotificationPreference(models.Model):
    user = models.OneToOneField(settings.AUTH_USER_MODEL, on_delete=models.CASCADE)
    push_enabled = models.BooleanField(default=True)
    email_enabled = models.BooleanField(default=False)
    days_before_due = models.PositiveSmallIntegerField(default=3)  # reminder lead time
    fcm_token = models.CharField(max_length=255, blank=True)  # store per device if you want a separate table
