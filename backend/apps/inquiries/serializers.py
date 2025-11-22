from rest_framework import serializers
from apps.inquiries.models import Inquiry
from apps.listings.models import Property

class PropertyTinySerializer(serializers.ModelSerializer):
    class Meta:
        model = Property
        fields = ("id", "title")

class InquirySerializer(serializers.ModelSerializer):
    # Write with property_id; read returns tiny property object
    property_id = serializers.PrimaryKeyRelatedField(
        source="property", queryset=Property.objects.all(), write_only=True
    )
    property = PropertyTinySerializer(read_only=True)

    # make these optional (guests will be validated below)
    name = serializers.CharField(required=False, allow_blank=True)
    email = serializers.EmailField(required=False, allow_blank=True)
    phone = serializers.CharField(required=False, allow_blank=True)
    message = serializers.CharField(required=False, allow_blank=True)

    class Meta:
        model = Inquiry
        fields = (
            "id", "property", "property_id",
            "name", "email", "phone", "message", "created_at",
        )
        read_only_fields = ("id", "created_at", "property")

    def validate(self, attrs):
        req = self.context.get("request")
        user = getattr(req, "user", None)

        # If the user is anonymous, require minimal contact info
        if not (user and user.is_authenticated):
            name = (attrs.get("name") or "").strip()
            email = (attrs.get("email") or "").strip()
            phone = (attrs.get("phone") or "").strip()
            if not name:
                raise serializers.ValidationError({"name": "This field is required for guests."})
            if not email and not phone:
                raise serializers.ValidationError({"email": "Provide email or phone for guests."})
        return attrs

    def create(self, validated_data):
        req = self.context.get("request")
        user = req.user if (req and hasattr(req, "user") and req.user.is_authenticated) else None

        # Pop optional contact fields; we’ll backfill from user if missing
        name = (validated_data.pop("name", "") or "").strip()
        email = (validated_data.pop("email", "") or "").strip()
        phone = (validated_data.pop("phone", "") or "").strip()

        if user:
            if not name:
                full_name = user.get_full_name() if hasattr(user, "get_full_name") else ""
                name = full_name or getattr(user, "name", "") or getattr(user, "username", "")
            if not email:
                email = getattr(user, "email", "") or email
            if not phone:
                # common places a phone might live
                phone = (
                    getattr(user, "phone", "") or
                    getattr(getattr(user, "profile", None), "phone", "") or
                    phone
                )

        return Inquiry.objects.create(user=user, name=name, email=email, phone=phone, **validated_data)
