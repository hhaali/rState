from rest_framework import viewsets, permissions
from rest_framework.exceptions import PermissionDenied
from .models import Viewing
from .serializers import ViewingSerializer

class ViewingViewSet(viewsets.ModelViewSet):
    serializer_class = ViewingSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        u = self.request.user
        if u.is_agent():
            return Viewing.objects.filter(property__agent=u)
        if u.is_owner():
            return Viewing.objects.filter(property__owner=u)
        return Viewing.objects.filter(consumer=u)

    def perform_create(self, serializer):
        u = self.request.user
        if not u.is_authenticated:
            raise PermissionDenied("Not allowed.")
        serializer.save(consumer=u)
