import django_filters as filters
#from .models import Property
from django.db.models import Q
from .models import City, Neighborhood, Amenity, Property

class PropertyFilter(filters.FilterSet):
    min_price = filters.NumberFilter(field_name="price", lookup_expr="gte")
    max_price = filters.NumberFilter(field_name="price", lookup_expr="lte")
    bedrooms = filters.NumberFilter(field_name="bedrooms", lookup_expr="exact")
    bathrooms = filters.NumberFilter(field_name="bathrooms", lookup_expr="exact")
    country = filters.CharFilter(field_name="city__country__iso2", lookup_expr="iexact")
    city = filters.CharFilter(field_name="city__name_en", lookup_expr="icontains")
    neighborhood = filters.CharFilter(field_name="neighborhood__name_en", lookup_expr="icontains")
    category = filters.CharFilter(field_name="category__slug", lookup_expr="iexact")
    
    for_sale = filters.BooleanFilter(field_name="is_for_sale")
    for_rent  = filters.BooleanFilter(field_name="is_for_rent")
    min_sale  = filters.NumberFilter(field_name="sale_price", lookup_expr="gte")
    max_sale  = filters.NumberFilter(field_name="sale_price", lookup_expr="lte")
    min_rent  = filters.NumberFilter(field_name="rent_price", lookup_expr="gte")
    max_rent  = filters.NumberFilter(field_name="rent_price", lookup_expr="lte")

    class Meta:
        model = Property
        fields = ["country", "city", "neighborhood", "property_type", "is_published", "category"]


class CityFilter(filters.FilterSet):
    name = filters.CharFilter(method="filter_name")
    country = filters.NumberFilter(field_name="country_id")
    country_iso2 = filters.CharFilter(field_name="country__iso2", lookup_expr="iexact")

    class Meta:
        model = City
        fields = ["name", "country", "country_iso2"]

    def filter_name(self, qs, name, value):
        return qs.filter(Q(name_en__icontains=value) | Q(name_ar__icontains=value))

class NeighborhoodFilter(filters.FilterSet):
    name = filters.CharFilter(method="filter_name")
    city = filters.NumberFilter(field_name="city_id")

    class Meta:
        model = Neighborhood
        fields = ["name", "city"]

    def filter_name(self, qs, name, value):
        return qs.filter(Q(name_en__icontains=value) | Q(name_ar__icontains=value))

class AmenityFilter(filters.FilterSet):
    name = filters.CharFilter(method="filter_name")

    class Meta:
        model = Amenity
        fields = ["name"]

    def filter_name(self, qs, name, value):
        return qs.filter(Q(name_en__icontains=value) | Q(name_ar__icontains=value))
