from rest_framework import serializers
from django.contrib.auth import get_user_model

from .models import (
    City, Neighborhood, Amenity, Property, PropertyImage,
    Country, PropertyCategory, PaymentFrequency,
    PropertyOwnership, PaymentPlan, Installment,
)

User = get_user_model()

# ---------- i18n helpers (column-based) ----------

def pick_lang(request) -> str:
    """priority: ?lang=xx then Accept-Language header; default 'en'"""
    if request is None:
        return "en"
    q = getattr(request, "query_params", {})
    qlang = q.get("lang") if q else None
    if qlang:
        return qlang.split("-", 1)[0].lower()
    header = (request.headers.get("Accept-Language") or "").split(",", 1)[0]
    return (header.split("-", 1)[0] or "en").lower()

def tr_2(obj, en_field: str, ar_field: str, lang: str) -> str:
    """return ar then fallback to en (if lang=ar), or en then ar otherwise"""
    if lang == "ar":
        return getattr(obj, ar_field, "") or getattr(obj, en_field, "") or ""
    return getattr(obj, en_field, "") or getattr(obj, ar_field, "") or ""

# ---------- Cities / Neighborhoods / Amenities ----------

class CitySerializer(serializers.ModelSerializer):
    country = serializers.PrimaryKeyRelatedField(read_only=True)
    country_id = serializers.PrimaryKeyRelatedField(queryset=Country.objects.all(), source="country", write_only=True, required=False)
    name_i18n = serializers.SerializerMethodField()

    class Meta:
        model = City
        fields = ("id", "country", "country_id", "name_en", "name_ar", "name_i18n")

    def get_name_i18n(self, obj):
        from .serializers import pick_lang, tr_2  # or import at top if you prefer
        return tr_2(obj, "name_en", "name_ar", pick_lang(self.context.get("request")))


class NeighborhoodSerializer(serializers.ModelSerializer):
    city = CitySerializer(read_only=True)
    city_id = serializers.PrimaryKeyRelatedField(queryset=City.objects.all(), source="city", write_only=True)
    name_i18n = serializers.SerializerMethodField()

    class Meta:
        model = Neighborhood
        fields = ("id", "name_en", "name_ar", "name_i18n", "city", "city_id")

    def get_name_i18n(self, obj):
        return tr_2(obj, "name_en", "name_ar", pick_lang(self.context.get("request")))

class AmenitySerializer(serializers.ModelSerializer):
    name_i18n = serializers.SerializerMethodField()

    class Meta:
        model = Amenity
        fields = ("id", "name_en", "name_ar", "name_i18n")

    def get_name_i18n(self, obj):
        return tr_2(obj, "name_en", "name_ar", pick_lang(self.context.get("request")))

# ---------- Country / Category / Payment Frequency ----------

class CountrySerializer(serializers.ModelSerializer):
    name_i18n = serializers.SerializerMethodField()

    class Meta:
        model = Country
        fields = ("id", "iso2", "name_en", "name_ar", "name_i18n")

    def get_name_i18n(self, obj):
        return tr_2(obj, "name_en", "name_ar", pick_lang(self.context.get("request")))

class PropertyCategorySerializer(serializers.ModelSerializer):
    name_i18n = serializers.SerializerMethodField()

    class Meta:
        model = PropertyCategory
        fields = ("id", "slug", "name_en", "name_ar", "sort_order", "is_active", "name_i18n")

    def get_name_i18n(self, obj):
        return tr_2(obj, "name_en", "name_ar", pick_lang(self.context.get("request")))

class PaymentFrequencySerializer(serializers.ModelSerializer):
    name_i18n = serializers.SerializerMethodField()

    class Meta:
        model = PaymentFrequency
        fields = ("id", "code", "months_interval", "name_en", "name_ar", "sort_order", "is_active", "name_i18n")

    def get_name_i18n(self, obj):
        return tr_2(obj, "name_en", "name_ar", pick_lang(self.context.get("request")))

# ---------- Property & Images ----------

class PropertyImageSerializer(serializers.ModelSerializer):
    url = serializers.SerializerMethodField()

    class Meta:
        model = PropertyImage
        fields = ("id", "url")

    def get_url(self, obj):
        try:
            url = obj.image.url  # raises if file missing
        except Exception:
            return None
        request = self.context.get("request")
        return request.build_absolute_uri(url) if request else url


class PropertySerializer(serializers.ModelSerializer):
    city = CitySerializer(read_only=True)
    city_id = serializers.PrimaryKeyRelatedField(queryset=City.objects.select_related("country").all(), source="city", write_only=True)
    neighborhood = NeighborhoodSerializer(read_only=True)
    city_id = serializers.PrimaryKeyRelatedField(queryset=City.objects.all(), source="city", write_only=True)
    neighborhood_id = serializers.PrimaryKeyRelatedField(queryset=Neighborhood.objects.all(), source="neighborhood", write_only=True)
    amenities = AmenitySerializer(many=True, read_only=True)
    amenity_ids = serializers.PrimaryKeyRelatedField(queryset=Amenity.objects.all(), many=True, write_only=True, source="amenities")
    images = PropertyImageSerializer(many=True, read_only=True)

    # Category (DB lookup)
    category = PropertyCategorySerializer(read_only=True)
    category_id = serializers.PrimaryKeyRelatedField(queryset=PropertyCategory.objects.all(), source="category", write_only=True, required=False, allow_null=True)

    # moderation / assignment
    status = serializers.CharField(read_only=True)
    is_verified = serializers.BooleanField(read_only=True)
    published_at = serializers.DateTimeField(read_only=True)
    agent_id = serializers.PrimaryKeyRelatedField(queryset=User.objects.all(), source="agent", write_only=True, required=False, allow_null=True)

    class Meta:
        model = Property
        fields = (
            "id", "owner", "title", "description", "price",
            "property_type",  # rent/sale
            "is_for_sale", "is_for_rent",
            "sale_price", "rent_price",
            "category", "category_id",
            "bedrooms", "bathrooms", "area_sqm",
            "exact_address", "latitude", "longitude", "country", "country_id",
            "city", "neighborhood", "city_id", "neighborhood_id",
            "amenities", "amenity_ids", "cover_image", "images",
            "is_published", "created_at", "status", "is_verified", "published_at",
            "agent_id",
        )
        read_only_fields = ("owner",)

    def create(self, validated_data):
        amenities = validated_data.pop("amenities", [])
        prop = Property.objects.create(owner=self.context["request"].user, **validated_data)
        if amenities:
            prop.amenities.set(amenities)
        return prop

    def update(self, instance, validated_data):
        amenities = validated_data.pop("amenities", None)
        for attr, val in validated_data.items():
            setattr(instance, attr, val)
        instance.save()
        if amenities is not None:
            instance.amenities.set(amenities)
        return instance
    
    def validate(self, attrs):
        city = attrs.get("city") or getattr(self.instance, "city", None)
        neighborhood = attrs.get("neighborhood") or getattr(self.instance, "neighborhood", None)
        if city and neighborhood and neighborhood.city_id != city.id:
            raise serializers.ValidationError({"neighborhood_id": "Neighborhood does not belong to the selected city."})
        return attrs


# ---------- Ownership & payments ----------

class PropertyOwnershipSerializer(serializers.ModelSerializer):
    class Meta:
        model = PropertyOwnership
        fields = ("id", "user", "property", "role", "start_date")

class PaymentPlanCreateSerializer(serializers.ModelSerializer):
    class Meta:
        model = PaymentPlan
        fields = ("id", "ownership", "principal_amount", "maintenance_deposit", "frequency", "num_installments", "first_due_on")

class InstallmentSerializer(serializers.ModelSerializer):
    class Meta:
        model = Installment
        fields = ("id", "due_on", "amount", "is_maintenance", "paid_on", "payment_ref")

class PaymentPlanDetailSerializer(serializers.ModelSerializer):
    installments = InstallmentSerializer(many=True, read_only=True)
    class Meta:
        model = PaymentPlan
        fields = ("id","principal_amount","maintenance_deposit","frequency","num_installments","first_due_on","installments")

class PropertyDetailSerializer(PropertySerializer):
    payment_plans = serializers.SerializerMethodField()

    class Meta(PropertySerializer.Meta):
        fields = PropertySerializer.Meta.fields + ("payment_plans",)

    def get_payment_plans(self, obj):
        plans = PaymentPlan.objects.filter(ownership__property=obj).select_related("frequency").prefetch_related("installments")
        return PaymentPlanDetailSerializer(plans, many=True).data
