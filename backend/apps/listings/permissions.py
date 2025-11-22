from rest_framework.permissions import BasePermission, SAFE_METHODS

class IsOwnerOrReadOnly(BasePermission):
    def has_object_permission(self, request, view, obj):
        if request.method in SAFE_METHODS:
            return True
        return getattr(obj, "owner_id", None) == getattr(request.user, "id", None)

class IsReader(BasePermission):
    def has_permission(self, request, view):
        # Everyone can read; write requires auth
        return True if request.method in SAFE_METHODS else request.user and request.user.is_authenticated

class IsOwnerOrAgentOrAdmin(BasePermission):
    def has_object_permission(self, request, view, obj):
        if request.method in SAFE_METHODS:
            return True
        u = request.user
        if not u or not u.is_authenticated:
            return False
        return (
            obj.owner_id == u.id or
            (obj.agent_id == u.id) or
            getattr(u, "is_admin", lambda: False)() or
            u.is_superuser
        )

class IsSupportOrAdmin(BasePermission):
    def has_permission(self, request, view):
        u = request.user
        return bool(u and u.is_authenticated and (getattr(u, "is_support", lambda: False)() or getattr(u, "is_admin", lambda: False)() or u.is_superuser))
