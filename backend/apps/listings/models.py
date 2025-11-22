from django.db import models
from django.conf import settings

# apps/listings/models.py (near the top)
def _default_names():
    # Historical helper for old migrations that created JSONField 'names'
    # Keep even if not used by current models.
    return {}

# ---------- Existing models (kept) ----------

class City(models.Model):
    country = models.ForeignKey('Country', on_delete=models.CASCADE, related_name="cities", null=True, blank=True)
    name_en = models.CharField(max_length=120, blank=True, default="")
    name_ar = models.CharField(max_length=120, blank=True, default="")
    
    class Meta:
        constraints = [
            models.UniqueConstraint(fields=["country", "name_en"], name="uniq_city_country_name_en"),
            models.UniqueConstraint(fields=["country", "name_ar"], name="uniq_city_country_name_ar"),
        ]

    def __str__(self):
        return self.name_en or self.name_ar

class Neighborhood(models.Model):
    city = models.ForeignKey(City, on_delete=models.CASCADE, related_name="neighborhoods")
    # name = models.CharField(max_length=120)  # DEPRECATE
    name_en = models.CharField(max_length=120, blank=True, default="")
    name_ar = models.CharField(max_length=120, blank=True, default="")
    def __str__(self): return f"{self.name_en or self.name_ar} ({self.city})"

class Amenity(models.Model):
    # name = models.CharField(max_length=80, unique=True)  # DEPRECATE or keep as slug
    name_en = models.CharField(max_length=120, blank=True, default="")
    name_ar = models.CharField(max_length=120, blank=True, default="")
    class Meta:
        constraints = []  # If you previously enforced unique name, decide how to handle per-language uniqueness
    def __str__(self): return self.name_en or self.name_ar

# ---------- New lookup models (DB-driven & localization-ready) ----------

class Country(models.Model):
    iso2 = models.CharField(max_length=2, unique=True)
    # REPLACE JSONField with explicit columns
    name_en = models.CharField(max_length=120, blank=True, default="")
    name_ar = models.CharField(max_length=120, blank=True, default="")

    class Meta:
        ordering = ["iso2"]

    def __str__(self):
        # prefer EN, then AR, then ISO code
        return self.name_en or self.name_ar or self.iso2


class PropertyCategory(models.Model):
    """
    Category of property: flat/villa/office/shop (separate from listing 'property_type' rent/sale).
    """
    slug = models.SlugField(max_length=32, unique=True)
    # REPLACE JSONField with explicit columns
    name_en = models.CharField(max_length=120, blank=True, default="")
    name_ar = models.CharField(max_length=120, blank=True, default="")
    sort_order = models.PositiveIntegerField(default=0)
    is_active = models.BooleanField(default=True)

    class Meta:
        ordering = ["sort_order", "slug"]

    def __str__(self):
        return self.name_en or self.name_ar or self.slug


class PaymentFrequency(models.Model):
    code = models.SlugField(max_length=32, unique=True)   # monthly/quarterly/yearly
    months_interval = models.PositiveSmallIntegerField()  # 1, 3, 12
    # REPLACE JSONField with explicit columns
    name_en = models.CharField(max_length=120, blank=True, default="")
    name_ar = models.CharField(max_length=120, blank=True, default="")
    sort_order = models.PositiveIntegerField(default=0)
    is_active = models.BooleanField(default=True)

    class Meta:
        ordering = ["sort_order", "code"]

    def __str__(self):
        return self.name_en or self.name_ar or self.code

# ---------- Property & images (extended with precise location + category FK) ----------

class Property(models.Model):
    TYPE_CHOICES = [
        ("rent", "For Rent"),
        ("sale", "For Sale"),
    ]

    class Status(models.TextChoices):
        DRAFT = "DRAFT", "Draft"
        PUBLISHED = "PUBLISHED", "Published"
        UNDER_REVIEW = "UNDER_REVIEW", "Under Review"
        ARCHIVED = "ARCHIVED", "Archived"

    title = models.CharField(max_length=200)
    description = models.TextField()
    price = models.DecimalField(max_digits=12, decimal_places=2)

    # Listing type (existing field preserved)
    property_type = models.CharField(max_length=10, choices=TYPE_CHOICES)

    # NEW: Category FK (flat/villa/office/shop), optional during migration
    category = models.ForeignKey(PropertyCategory, on_delete=models.PROTECT, null=True, blank=True, related_name="properties")

    bedrooms = models.PositiveIntegerField(default=0)
    bathrooms = models.PositiveIntegerField(default=0)
    area_sqm = models.PositiveIntegerField(default=0)

    country = models.ForeignKey(Country, on_delete=models.PROTECT, related_name="properties", null=True, blank=True)
    city = models.ForeignKey(City, on_delete=models.PROTECT, related_name="properties")
    neighborhood = models.ForeignKey(Neighborhood, on_delete=models.PROTECT, related_name="properties")

    # NEW: precise location fields
    exact_address = models.CharField(max_length=255, blank=True)
    latitude = models.DecimalField(max_digits=9, decimal_places=6, null=True, blank=True)
    longitude = models.DecimalField(max_digits=9, decimal_places=6, null=True, blank=True)

    amenities = models.ManyToManyField(Amenity, blank=True, related_name="properties")
    cover_image = models.ImageField(upload_to="listings/covers/", blank=True, null=True)

    is_published = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    published_at = models.DateTimeField(null=True, blank=True)

    owner = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="properties")
    agent = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, null=True, blank=True, related_name="agent_listings")

    status = models.CharField(max_length=20, choices=Status.choices, default=Status.DRAFT)
    is_verified = models.BooleanField(default=False)

    is_for_sale = models.BooleanField(default=False)
    is_for_rent = models.BooleanField(default=False)

    sale_price = models.DecimalField(max_digits=12, decimal_places=2, null=True, blank=True)
    rent_price = models.DecimalField(max_digits=12, decimal_places=2, null=True, blank=True)
    rent_frequency = models.ForeignKey(
        'PaymentFrequency', on_delete=models.SET_NULL, null=True, blank=True,
        help_text="Monthly/Quarterly/Yearly for rentals"
    )

    class Meta:
        ordering = ["-created_at"]

    def __str__(self):
        return self.title

class PropertyImage(models.Model):
    property = models.ForeignKey(Property, on_delete=models.CASCADE, related_name="images")
    image = models.ImageField(upload_to="listings/gallery/")

    def __str__(self):
        return f"Image for {self.property_id}"

# ---------- Payment plan models (installments + maintenance deposit) ----------

class PropertyOwnership(models.Model):
    ROLE_CHOICES = (
        ("buyer", "Buyer"),
        ("owner", "Owner"),
    )
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE)
    property = models.ForeignKey(Property, on_delete=models.CASCADE)
    role = models.CharField(max_length=16, choices=ROLE_CHOICES)
    start_date = models.DateField(auto_now_add=True)

    class Meta:
        unique_together = ("user", "property", "role")

class PaymentPlan(models.Model):
    ownership = models.OneToOneField(PropertyOwnership, on_delete=models.CASCADE, related_name="payment_plan")
    principal_amount = models.DecimalField(max_digits=14, decimal_places=2)
    maintenance_deposit = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    frequency = models.ForeignKey(PaymentFrequency, on_delete=models.PROTECT)
    num_installments = models.PositiveIntegerField()
    first_due_on = models.DateField()

    def __str__(self):
        return f"Plan {self.id} for ownership {self.ownership_id}"

class Installment(models.Model):
    plan = models.ForeignKey(PaymentPlan, on_delete=models.CASCADE, related_name="installments")
    due_on = models.DateField()
    amount = models.DecimalField(max_digits=12, decimal_places=2)
    is_maintenance = models.BooleanField(default=False)
    paid_on = models.DateField(null=True, blank=True)
    payment_ref = models.CharField(max_length=64, blank=True)

    class Meta:
        ordering = ["due_on", "id"]
