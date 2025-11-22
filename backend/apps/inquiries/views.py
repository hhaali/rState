from rest_framework import generics, permissions, viewsets
from rest_framework.exceptions import PermissionDenied
from .models import Inquiry
from .serializers import InquirySerializer

class MyInquiriesView(generics.ListAPIView):
    serializer_class = InquirySerializer
    permission_classes = [permissions.IsAuthenticated]
    def get_queryset(self):
        return Inquiry.objects.filter(user=self.request.user).select_related("property")

class ListingLeadsView(generics.ListAPIView):
    serializer_class = InquirySerializer
    permission_classes = [permissions.IsAuthenticated]
    def get_queryset(self):
        user = self.request.user
        qs = Inquiry.objects.select_related("property")
        # Adjust these role checks to your project’s user model
        if hasattr(user, "is_agent") and callable(user.is_agent) and user.is_agent():
            return qs.filter(property__agent=user)
        if hasattr(user, "is_owner") and callable(user.is_owner) and user.is_owner():
            return qs.filter(property__owner=user)
        if getattr(user, "is_superuser", False) or getattr(user, "is_staff", False) or (
            hasattr(user, "is_admin") and callable(user.is_admin) and user.is_admin()
        ):
            return qs
        raise PermissionDenied("Not allowed.")

class InquiryViewSet(viewsets.ModelViewSet):
    serializer_class = InquirySerializer

    def get_permissions(self):
        # Anyone can create; all other actions require auth
        if self.action == 'create':
            return [permissions.AllowAny()]
        return [permissions.IsAuthenticated()]

    def get_queryset(self):
        qs = Inquiry.objects.select_related('property', 'user')
        user = self.request.user

        if not user.is_authenticated:
            # For safety: listing/retrieve not allowed. (create doesn't use get_queryset)
            raise PermissionDenied('Authentication required.')

        flag = self.request.query_params.get('mine', '')
        flag = (flag or '').lower()

        # Allow GET /api/inquiries/?mine=1 | true | yes
        if flag in ('1', 'true', 'yes'):
            return qs.filter(user=user)

        # Staff/admin can list all (useful for dashboards)
        if getattr(user, 'is_staff', False) or getattr(user, 'is_superuser', False) or (
            hasattr(user, "is_admin") and callable(user.is_admin) and user.is_admin()
        ):
            return qs

        # Otherwise, listing is restricted unless "mine" is requested
        raise PermissionDenied('Listing inquiries is restricted.')

    def get_serializer_context(self):
        ctx = super().get_serializer_context()
        ctx['request'] = self.request
        return ctx