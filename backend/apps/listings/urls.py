from django.urls import path, include
from rest_framework.routers import DefaultRouter
from .views import (
    CityViewSet, NeighborhoodViewSet, AmenityViewSet, PropertyViewSet,
    CountryViewSet, PropertyCategoryViewSet, PaymentFrequencyViewSet,
    PropertyOwnershipViewSet, PaymentPlanViewSet, InstallmentViewSet,
)

router = DefaultRouter()
router.register(r"countries", CountryViewSet)
router.register(r"categories", PropertyCategoryViewSet)
router.register(r"payment-frequencies", PaymentFrequencyViewSet)

router.register(r"cities", CityViewSet)
router.register(r"neighborhoods", NeighborhoodViewSet)
router.register(r"amenities", AmenityViewSet)
router.register(r"properties", PropertyViewSet, basename="properties")

router.register(r"ownerships", PropertyOwnershipViewSet)
router.register(r"payments/plans", PaymentPlanViewSet)
router.register(r"payments/installments", InstallmentViewSet, basename="installments")

urlpatterns = [
    path("", include(router.urls)),
]
