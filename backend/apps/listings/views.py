from rest_framework import viewsets, permissions
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework.exceptions import PermissionDenied
from .filters import CityFilter, PropertyFilter

from .models import (
    City, Neighborhood, Amenity, Property, PropertyImage,
    Country, PropertyCategory, PaymentFrequency,
    PropertyOwnership, PaymentPlan, Installment,
)
from .serializers import (
    CitySerializer, NeighborhoodSerializer, AmenitySerializer,
    PropertySerializer, PropertyImageSerializer,
    CountrySerializer, PropertyCategorySerializer, PaymentFrequencySerializer,
    PropertyOwnershipSerializer, PaymentPlanCreateSerializer, InstallmentSerializer, PropertyDetailSerializer
)
from .permissions import IsReader, IsOwnerOrAgentOrAdmin, IsSupportOrAdmin

# --- Lookups ---

class CountryViewSet(viewsets.ReadOnlyModelViewSet):
    queryset = Country.objects.all().order_by("iso2")
    serializer_class = CountrySerializer
    permission_classes = [permissions.AllowAny]

class PropertyCategoryViewSet(viewsets.ReadOnlyModelViewSet):
    queryset = PropertyCategory.objects.filter(is_active=True).order_by("sort_order", "slug")
    serializer_class = PropertyCategorySerializer
    permission_classes = [permissions.AllowAny]

class PaymentFrequencyViewSet(viewsets.ReadOnlyModelViewSet):
    queryset = PaymentFrequency.objects.filter(is_active=True).order_by("sort_order", "code")
    serializer_class = PaymentFrequencySerializer
    permission_classes = [permissions.AllowAny]

# --- Core models ---

# apps/listings/views.py (snippets)
class CityViewSet(viewsets.ModelViewSet):
    queryset = City.objects.select_related("country").order_by("name_en")
    serializer_class = CitySerializer
    permission_classes = [permissions.IsAuthenticatedOrReadOnly]
    filterset_class = CityFilter
    search_fields = ("name_en", "name_ar", "country__iso2")

class NeighborhoodViewSet(viewsets.ModelViewSet):
    queryset = Neighborhood.objects.select_related("city").all().order_by("name_en")
    serializer_class = NeighborhoodSerializer
    permission_classes = [permissions.IsAuthenticatedOrReadOnly]

class AmenityViewSet(viewsets.ModelViewSet):
    queryset = Amenity.objects.all().order_by("name_en")
    serializer_class = AmenitySerializer
    permission_classes = [permissions.IsAuthenticatedOrReadOnly]

class PropertyViewSet(viewsets.ModelViewSet):
    """
    Public list/retrieve of PUBLISHED properties.
    Auth + role is required for create/update/destroy and custom actions.
    """
    serializer_class = PropertySerializer
    filterset_class = PropertyFilter
    search_fields = (
        "title", "description",
        "city__country__name_en", "city__country__name_ar",
        "city__name_en", "city__name_ar",
        "neighborhood__name_en", "neighborhood__name_ar",
        "category__slug",
    )
    ordering_fields = ("price", "created_at", "area_sqm")

    def get_queryset(self):
        qs = (
            Property.objects
            .select_related("city", "neighborhood", "owner", "category")
            .prefetch_related("amenities", "images")
        )
        # Guests (and everyone) see only published items on read actions
        if self.action in ("list", "retrieve"):
            req = getattr(self, 'request', None)
            # allow owners to list their own listings by passing ?mine=1
            if req and getattr(req, 'user', None) and req.user.is_authenticated and req.query_params.get('mine'):
                return qs.filter(owner=req.user)
            return qs.filter(is_published=True, status=Property.Status.PUBLISHED)
        return qs

    def get_permissions(self):
        # Anyone can read (your IsReader already allows SAFE_METHODS)
        if self.action in ("list", "retrieve"):
            return [IsReader()]
        # Create requires auth (owner/agent rule enforced in perform_create)
        if self.action in ("create",):
            return [permissions.IsAuthenticated()]
        # Update/Destroy require auth + object-level owner/agent/admin
        if self.action in ("update", "partial_update", "destroy"):
            return [permissions.IsAuthenticated(), IsOwnerOrAgentOrAdmin()]
        # Custom actions declare their own permission_classes below
        return super().get_permissions()

    def get_serializer_class(self):
        return PropertyDetailSerializer if self.action == "retrieve" else PropertySerializer

    def perform_create(self, serializer):
        u = self.request.user
        # Keep your role rule: only agents/owners/superuser can create
        is_agent = getattr(u, "is_agent", lambda: False)()
        is_owner = getattr(u, "is_owner", lambda: False)()
        if not (is_agent or is_owner or getattr(u, "is_superuser", False)):
            raise PermissionDenied("Only agents/owners can create listings.")
        # Default owner to creating user if not provided
        owner = serializer.validated_data.get("owner", u)
        serializer.save(owner=owner)

    # ---------- Custom actions ----------

    @action(detail=True, methods=["post"], permission_classes=[permissions.IsAuthenticated, IsOwnerOrAgentOrAdmin])
    def add_image(self, request, pk=None):
        prop = self.get_object()
        image_file = request.FILES.get("image")
        if not image_file:
            return Response({"detail": "No image provided."}, status=400)
        img = PropertyImage.objects.create(property=prop, image=image_file)
        return Response(PropertyImageSerializer(img, context={"request": request}).data, status=201)

    @action(detail=True, methods=["post"], permission_classes=[IsSupportOrAdmin])
    def verify(self, request, pk=None):
        prop = self.get_object()
        prop.is_verified = True
        if prop.status == prop.Status.DRAFT:
            prop.status = prop.Status.PUBLISHED
        prop.save(update_fields=["is_verified", "status"])
        return Response({"status": "verified"})

    @action(detail=True, methods=["post"], permission_classes=[IsSupportOrAdmin])
    def moderate(self, request, pk=None):
        """Set status to UNDER_REVIEW or ARCHIVED based on payload."""
        prop = self.get_object()
        new_status = request.data.get("status")
        if new_status not in [s[0] for s in prop.Status.choices]:
            return Response({"detail": "invalid status"}, status=400)
        prop.status = new_status
        prop.save(update_fields=["status"])
        return Response({"status": prop.status})

    @action(detail=True, methods=["post"], permission_classes=[permissions.IsAuthenticated, IsOwnerOrAgentOrAdmin])
    def set_cover(self, request, pk=None):
        prop = self.get_object()
        image_id = request.data.get("image_id")
        if not image_id:
            return Response({"detail": "image_id is required"}, status=400)
        try:
            img = prop.images.get(id=image_id)
        except PropertyImage.DoesNotExist:
            return Response({"detail": "not found"}, status=404)
        prop.cover_image = img.image
        prop.save(update_fields=["cover_image"])
        return Response(PropertyImageSerializer(img, context={"request": request}).data)

# --- Ownership & payments ---

class PropertyOwnershipViewSet(viewsets.ModelViewSet):
    queryset = PropertyOwnership.objects.all()
    serializer_class = PropertyOwnershipSerializer
    permission_classes = [permissions.IsAuthenticated]

class PaymentPlanViewSet(viewsets.ModelViewSet):
    queryset = PaymentPlan.objects.select_related("ownership", "frequency").all()
    serializer_class = PaymentPlanCreateSerializer
    permission_classes = [permissions.IsAuthenticated]

class InstallmentViewSet(viewsets.ReadOnlyModelViewSet):
    serializer_class = InstallmentSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        qs = Installment.objects.select_related("plan", "plan__ownership").all()
        mine = self.request.query_params.get("mine")
        status_q = self.request.query_params.get("status")  # due|paid
        user = self.request.user if self.request and self.request.user.is_authenticated else None
        if mine and user:
            qs = qs.filter(plan__ownership__user=user)
        if status_q == "due":
            qs = qs.filter(paid_on__isnull=True)
        elif status_q == "paid":
            qs = qs.filter(paid_on__isnull=False)
        return qs.order_by("due_on", "id")
