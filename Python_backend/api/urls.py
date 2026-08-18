# Python_backend/api/urls.py

from django.urls import path
from . import views

urlpatterns = [
    # Test
    path('test/', views.test_view, name='test'),

    # ============================================================
    # DJANGO AUTH (Email/Password)
    # ============================================================
    path('auth/login/', views.LoginView.as_view(), name='login'),
    path('auth/register/', views.RegisterView.as_view(), name='register'),
    
    # ============================================================
    # FIREBASE AUTH (Google)
    # ============================================================
    path('firebase-login/', views.FirebaseLoginView.as_view(), name='firebase_login'),
    path('register-profile/', views.RegisterProfileView.as_view(), name='register_profile'),
    
    # ============================================================
    # JOBS
    # ============================================================
    path('jobs/', views.JobListView.as_view(), name='job_list'),
    path('jobs/create/', views.CreateJobView.as_view(), name='create_job'),
    path('jobs/<int:job_id>/', views.JobDetailView.as_view(), name='job_detail'),
    path('admin/jobs/', views.AdminJobListView.as_view(), name='admin_job_list'),
    path('admin/jobs/pending/', views.PendingJobListView.as_view(), name='pending_jobs'),
    path('admin/jobs/<int:job_id>/', views.AdminJobDetailView.as_view(), name='admin_job_detail'),
    path('admin/jobs/<int:job_id>/approve/', views.ApproveJobView.as_view(), name='approve_job'),
    path('users/', views.AdminUserListView.as_view(), name='user_list'),
    path('users/<int:user_id>/', views.AdminUserDetailView.as_view(), name='suspend_user'),
    path('match-jobs/', views.MatchJobsView.as_view(), name='match_jobs'),
    
    # ============================================================
    # PORTFOLIO
    # ============================================================
    path('portfolio/upload/', views.UploadPortfolioView.as_view(), name='upload_portfolio'),
    path('portfolio/', views.PortfolioListView.as_view(), name='portfolio_list'),
    path('portfolio/<int:pk>/', views.PortfolioDetailView.as_view(), name='portfolio_detail'),
    
    # ============================================================
    # APPLICATIONS
    # ============================================================
    path('apply/', views.ApplyJobView.as_view(), name='apply_job'),
    path('my-applications/', views.UserApplicationsView.as_view(), name='my_applications'),
]
