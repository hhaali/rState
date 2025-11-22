from rest_framework import generics, permissions, viewsets, status
from rest_framework.decorators import action
from rest_framework.response import Response
from django.shortcuts import get_object_or_404

from .models import Favorite
from .serializers import FavoriteSerializer


class FavoriteViewSet(viewsets.ModelViewSet):
    permission_classes = [permissions.IsAuthenticated]
    serializer_class = FavoriteSerializer

    def get_queryset(self):
        # Always scoped to the logged-in user
        return Favorite.objects.filter(user=self.request.user).select_related("property")

    def perform_create(self, serializer):
        # user is enforced server-side
        serializer.save(user=self.request.user)

    @action(detail=False, methods=["post"])
    def toggle(self, request):
        property_id = request.data.get("property_id")
        if not property_id:
            return Response({"detail": "property_id is required"}, status=status.HTTP_400_BAD_REQUEST)

        fav, created = Favorite.objects.get_or_create(user=request.user, property_id=property_id)
        if not created:
            fav.delete()
            return Response({"status": "removed"}, status=status.HTTP_200_OK)
        return Response({"status": "added"}, status=status.HTTP_201_CREATED)

class FavoriteListCreateView(generics.ListCreateAPIView):
    serializer_class = FavoriteSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return Favorite.objects.filter(user=self.request.user).select_related("property")

    def perform_create(self, serializer):
        # Import here to avoid module-level cross-import
        from apps.listings.models import Property
        prop = get_object_or_404(Property, pk=self.request.data.get("property_id"))
        serializer.save(user=self.request.user, property=prop)

class FavoriteDeleteView(generics.DestroyAPIView):
    serializer_class = FavoriteSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_object(self):
        prop_id = self.kwargs["property_id"]
        return get_object_or_404(Favorite, user=self.request.user, property_id=prop_id)
    