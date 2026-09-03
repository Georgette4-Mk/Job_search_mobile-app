# Python_backend/api/serializers.py

from rest_framework import serializers
from .models import Artisan, Employer, Job, Portfolio, Application


class ArtisanSerializer(serializers.ModelSerializer):
    user_type = serializers.SerializerMethodField()
    
    class Meta:
        model = Artisan
        fields = '__all__'
    
    def get_user_type(self, obj):
        return 'artisan'


class EmployerSerializer(serializers.ModelSerializer):
    user_type = serializers.SerializerMethodField()
    
    class Meta:
        model = Employer
        fields = '__all__'
    
    def get_user_type(self, obj):
        return 'employer'


class PortfolioSerializer(serializers.ModelSerializer):
    class Meta:
        model = Portfolio
        fields = '__all__'


class JobSerializer(serializers.ModelSerializer):
    class Meta:
        model = Job
        fields = '__all__'


class ApplicationSerializer(serializers.ModelSerializer):
    class Meta:
        model = Application
        fields = '__all__'


class LoginRequestSerializer(serializers.Serializer):
    email = serializers.EmailField()
    password = serializers.CharField(write_only=True)


class RegisterRequestSerializer(serializers.Serializer):
    full_name = serializers.CharField()
    email = serializers.EmailField()
    password = serializers.CharField(write_only=True, min_length=6)
    phone = serializers.CharField(required=False, allow_blank=True)
    user_type = serializers.ChoiceField(choices=['artisan', 'employer'], required=False)
    company_name = serializers.CharField(required=False, allow_blank=True)


class PasswordResetRequestSerializer(serializers.Serializer):
    email = serializers.EmailField()


class PasswordResetConfirmSerializer(serializers.Serializer):
    token = serializers.CharField()
    new_password = serializers.CharField(write_only=True, min_length=6)


class JobCreateSerializer(serializers.Serializer):
    employer = serializers.IntegerField(required=False)
    uid = serializers.CharField(required=False)
    title = serializers.CharField()
    description = serializers.CharField()
    location = serializers.CharField()
    company = serializers.CharField(required=False, allow_blank=True)
    skills_required = serializers.ListField(child=serializers.CharField(), required=False)


class ApplicationCreateSerializer(serializers.Serializer):
    job = serializers.IntegerField()
    artisan = serializers.IntegerField()
    cover_letter = serializers.CharField(required=False, allow_blank=True)


class ApplicationStatusSerializer(serializers.Serializer):
    status = serializers.ChoiceField(choices=[choice[0] for choice in Application.STATUS_CHOICES])