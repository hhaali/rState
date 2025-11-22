# apps/favorites/urls.py
from django.urls import path
from .views import FavoriteViewSet, FavoriteDeleteView

# Map ViewSet actions explicitly
favorite_list_create = FavoriteViewSet.as_view({"get": "list", "post": "create"})
favorite_toggle = FavoriteViewSet.as_view({"post": "toggle"})

urlpatterns = [
    path("", favorite_list_create, name="favorite-list-create"),  # GET: list, POST: create
    path("toggle/", favorite_toggle, name="favorite-toggle"),     # POST: {"property_id": ...}
    path("<int:property_id>/", FavoriteDeleteView.as_view(), name="favorite-delete"),  # DELETE by property_id
]
