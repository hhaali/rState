from rest_framework import serializers
from .models import Viewing

class ViewingSerializer(serializers.ModelSerializer):
    class Meta:
        model = Viewing
        fields = ("id","property","consumer","scheduled_at","status","note","created_at")
        read_only_fields = ("consumer","status","created_at")
