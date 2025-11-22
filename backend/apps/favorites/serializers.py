from rest_framework import serializers
from .models import Favorite
from apps.listings.serializers import PropertySerializer
from apps.listings.models import Property

class FavoriteSerializer(serializers.ModelSerializer):
    # Nested property for read
    property = PropertySerializer(read_only=True)

    # Write-only field that points to the FK
    property_id = serializers.PrimaryKeyRelatedField(
        queryset=Property.objects.all(),
        write_only=True,
        source="property"
    )

    class Meta:
        model = Favorite
        fields = ("id", "property", "property_id", "created_at")

        fields = ("id", "property", "property_id", "created_at")

