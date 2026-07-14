from django.urls import path
from . import views

urlpatterns = [
    path('test/', views.test_view),
    path('portfolio/upload/', views.UploadPortfolioView.as_view()),
    path('portfolio/', views.PortfolioListView.as_view()),
    path('apply/', views.ApplyJobView.as_view()),
    path('my-applications/', views.UserApplicationsView.as_view()),
    path('jobs/', views.JobListView.as_view()),
    path('jobs/<int:job_id>/', views.JobDetailView.as_view()),
    path('match-jobs/', views.MatchJobsView.as_view()),
    path('firebase-login/', views.FirebaseLoginView.as_view()),
    path('register-profile/', views.RegisterProfileView.as_view()),
    path('jobs/create/', views.CreateJobView.as_view()),
]
