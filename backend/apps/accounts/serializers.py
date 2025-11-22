from rest_framework import serializers
from django.contrib.auth import get_user_model

User = get_user_model()

class UserPublicSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = ("id", "username", "first_name", "last_name", "avatar")

class RegisterSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, min_length=8)

    class Meta:
        model = User
        fields = ("username", "email", "password")

    def create(self, validated_data):
        user = User.objects.create_user(**validated_data)
        return user

class MeSerializer(serializers.ModelSerializer):
    role = serializers.CharField(read_only=True)
    full_name = serializers.SerializerMethodField()
    phone = serializers.SerializerMethodField()

    class Meta:
        model = User
        fields = ("id","username","email","first_name","last_name", 'full_name', "phone","avatar","role")

    def get_full_name(self, obj):
        if hasattr(obj, 'get_full_name'):
            name = obj.get_full_name()
            if name:
                return name
        # fallback
        name = f'{getattr(obj, "first_name", "")} {getattr(obj, "last_name", "")}'.strip()
        return name or getattr(obj, 'username', '')

    def get_phone(self, obj):
        # common places where phone might be stored
        return (
            getattr(obj, 'phone', '') or
            getattr(getattr(obj, 'profile', None), 'phone', '') or
            ''
        )
