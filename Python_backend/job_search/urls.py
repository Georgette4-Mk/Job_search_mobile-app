# Python_backend/job_search/urls.py

from django.contrib import admin
from django.urls import path, include
from rest_framework import permissions
from drf_yasg.views import get_schema_view
from drf_yasg import openapi

# ============================================================
# SWAGGER SCHEMA VIEW
# ============================================================
schema_view = get_schema_view(
    openapi.Info(
        title="JobSearch API",
        default_version='v1',
        description="""
        API documentation for JobSearch Platform.
        
        ## Authentication
        - Email/Password login uses Django authentication
        - Google login uses Firebase authentication
        
        ## Role-Based Access
        - **Artisan**: Can upload portfolios, apply for jobs, view matches
        - **Employer**: Can post jobs, view applications, manage jobs
        - **Admin**: Can approve/reject jobs, manage users
        
        ## Key Endpoints
        - `/api/auth/login/` - Login with email/password
        - `/api/auth/register/` - Register new user
        - `/api/jobs/` - List all approved jobs
        - `/api/jobs/create/` - Create new job (employer only)
        - `/api/portfolio/upload/` - Upload portfolio (artisan only)
        - `/api/apply/` - Apply for a job (artisan only)
        """,
        terms_of_service="https://www.jobsearch.com/terms/",
        contact=openapi.Contact(
            name="JobSearch Support",
            email="support@jobsearch.com",
            url="https://www.jobsearch.com"
        ),
        license=openapi.License(
            name="MIT License",
            url="https://opensource.org/licenses/MIT"
        ),
    ),
    public=True,
    permission_classes=(permissions.AllowAny,),
)

urlpatterns = [
    # ============================================================
    # DJANGO ADMIN
    # ============================================================
    path('admin/', admin.site.urls),
    
    # ============================================================
    # API ENDPOINTS
    # ============================================================
    path('api/', include('api.urls')),
    
    # ============================================================
    # SWAGGER UI
    # ============================================================
    path('swagger/', schema_view.with_ui('swagger', cache_timeout=0), name='schema-swagger-ui'),
    path('redoc/', schema_view.with_ui('redoc', cache_timeout=0), name='schema-redoc'),
    path('swagger.json/', schema_view.without_ui(cache_timeout=0), name='schema-json'),
]