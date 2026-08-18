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