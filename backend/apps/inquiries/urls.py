from django.urls import path
from rest_framework.routers import DefaultRouter
from .views import InquiryViewSet, ListingLeadsView

router = DefaultRouter()
router.register('', InquiryViewSet, basename='inquiries')

urlpatterns = router.urls + [
    path('leads/', ListingLeadsView.as_view(), name='listing_leads'),
]
