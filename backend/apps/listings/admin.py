from django.contrib import admin
from .models import (
    City, Neighborhood, Amenity, Property, PropertyImage,
    Country, PropertyCategory, PaymentFrequency,
    PropertyOwnership, PaymentPlan, Installment,
)

@admin.register(City)
class CityAdmin(admin.ModelAdmin):
    list_display = ("display_name", "country")
    search_fields = ("name_en", "name_ar", "country__name_en", "country__name_ar", "country__iso2")
    list_filter = ("country",)
    
    def display_name(self, obj):
        return obj.name_en or obj.name_ar
    display_name.short_description = "Name"

@admin.register(Neighborhood)
class NeighborhoodAdmin(admin.ModelAdmin):
    list_display = ("name_en", "name_ar", "city")
    search_fields = ("name_en", "name_ar", "city__name_en", "city__name_ar")

@admin.register(Amenity)
class AmenityAdmin(admin.ModelAdmin):
    list_display = ("display_name",)
    search_fields = ("name_en", "name_ar")

    def display_name(self, obj):
        return obj.name_en or obj.name_ar
    
class PropertyImageInline(admin.TabularInline):
    model = PropertyImage
    extra = 1

@admin.register(Property)
class PropertyAdmin(admin.ModelAdmin):
    list_display = (
        "title", "owner", "price", "property_type", "category",
        "city", "neighborhood", "is_published", "created_at",
    )
    list_filter = ("property_type", "category", "city", "neighborhood", "is_published")
    search_fields = (
        "title", "description",
        "city__name_en", "city__name_ar",
        "neighborhood__name_en", "neighborhood__name_ar",
    )
    inlines = [PropertyImageInline]

@admin.register(Country)
class CountryAdmin(admin.ModelAdmin):
    list_display = ("iso2", "name_en", "name_ar")
    search_fields = ("iso2", "name_en", "name_ar")

@admin.register(PropertyCategory)
class PropertyCategoryAdmin(admin.ModelAdmin):
    list_display = ("slug", "name_en", "name_ar", "sort_order", "is_active")
    list_filter = ("is_active",)
    search_fields = ("slug", "name_en", "name_ar")

@admin.register(PaymentFrequency)
class PaymentFrequencyAdmin(admin.ModelAdmin):
    list_display = ("code", "months_interval", "name_en", "name_ar", "sort_order", "is_active")
    list_filter = ("is_active",)
    search_fields = ("code", "name_en", "name_ar")

@admin.register(PropertyOwnership)
class PropertyOwnershipAdmin(admin.ModelAdmin):
    list_display = ("user", "property", "role", "start_date")
    list_filter = ("role",)

@admin.register(PaymentPlan)
class PaymentPlanAdmin(admin.ModelAdmin):
    list_display = ("ownership", "principal_amount", "frequency", "num_installments", "first_due_on")

@admin.register(Installment)
class InstallmentAdmin(admin.ModelAdmin):
    list_display = ("plan", "due_on", "amount", "is_maintenance", "paid_on")
    list_filter = ("is_maintenance", "paid_on")
