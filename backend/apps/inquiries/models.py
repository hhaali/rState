from django.db import models
from django.conf import settings

class Inquiry(models.Model):
    property = models.ForeignKey('listings.Property', on_delete=models.CASCADE, related_name='inquiries')
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, null=True, blank=True)
    name = models.CharField(max_length=120, blank=True)
    email = models.EmailField(blank=True)
    phone = models.CharField(max_length=50, blank=True)
    message = models.TextField(blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['-created_at']
        indexes = [models.Index(fields=['property','created_at'])]

    def __str__(self):
        return f'Inquiry #{self.id} prop={self.property_id}'
