from django.urls import path
from . import views

urlpatterns = [
    path('test/', views.test_view, name='test'),
    path('firebase-login/', views.FirebaseLoginView.as_view(), name='firebase_login'),
    path('register-profile/', views.RegisterProfileView.as_view(), name='register_profile'),
    path('jobs/', views.JobListView.as_view(), name='job_list'),
    path('jobs/create/', views.CreateJobView.as_view(), name='create_job'),
    path('jobs/<int:job_id>/', views.JobDetailView.as_view(), name='job_detail'),
    path('match-jobs/', views.MatchJobsView.as_view(), name='match_jobs'),
    path('portfolio/upload/', views.UploadPortfolioView.as_view(), name='upload_portfolio'),
    path('portfolio/', views.PortfolioListView.as_view(), name='portfolio_list'),
    path('apply/', views.ApplyJobView.as_view(), name='apply_job'),
    path('my-applications/', views.UserApplicationsView.as_view(), name='my_applications'),
]
