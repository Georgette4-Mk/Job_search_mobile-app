# Python_backend/api/views.py
from django.http import JsonResponse

def test_view(request):
    return JsonResponse({'status': 'ok', 'message': 'Backend is working!'})
from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework.parsers import MultiPartParser, FormParser
from django.utils import timezone
from django.contrib.auth.models import User
from .models import Portfolio, Application, Job, Artisan, Employer
from .serializers import PortfolioSerializer


class UploadPortfolioView(APIView):
    parser_classes = (MultiPartParser, FormParser)

    def post(self, request):
        serializer = PortfolioSerializer(data=request.data)
        if serializer.is_valid():
            serializer.save()
            return Response({"message": "Portfolio uploaded"})
        return Response(serializer.errors, status=400)


class PortfolioListView(APIView):
    def get(self, request):
        portfolios = Portfolio.objects.all()
        serializer = PortfolioSerializer(portfolios, many=True)
        return Response(serializer.data)


class ApplyJobView(APIView):
    def post(self, request):
        Application.objects.create(
            job_id=request.data['job'],
            artisan_id=request.data['artisan']
        )
        return Response({"message": "Applied"})


class UserApplicationsView(APIView):
    def get(self, request):
        artisan_id = request.GET.get('artisan')
        apps = Application.objects.filter(artisan_id=artisan_id)
        job_ids = apps.values_list('job_id', flat=True)
        return Response(list(job_ids))


class JobListView(APIView):
    def get(self, request):
        jobs = Job.objects.filter(is_active=True)
        data = []

        for job in jobs:
            data.append({
                "id": job.id,
                "title": job.title,
                "description": job.description,
                "location": job.location,
                "deadline": job.deadline,
                "is_expiring_soon": (job.deadline - timezone.now().date()).days <= 2
            })

        return Response(data)


class MatchJobsView(APIView):
    def get(self, request):
        artisan_id = request.GET.get('artisan')

        portfolios = Portfolio.objects.filter(artisan_id=artisan_id)
        jobs = Job.objects.filter(is_active=True)

        matched_jobs = []

        for job in jobs:
            score = 0

            for p in portfolios:
                if p.title.lower() in job.title.lower():
                    score += 2
                if p.title.lower() in job.description.lower():
                    score += 1

            if score > 0:
                matched_jobs.append({
                    "id": job.id,
                    "title": job.title,
                    "description": job.description,
                    "description": job.description,
                    "location": job.location,
                    "deadline": job.deadline,
                    "is_expiring_soon": (job.deadline - timezone.now().date()).days <= 2,
                    "match_score": score
                })

        return Response(sorted(matched_jobs, key=lambda x: -x['match_score']))


class FirebaseLoginView(APIView):
    def post(self, request):
        uid = request.data.get('uid')
        email = request.data.get('email')
        full_name = request.data.get('full_name', '')

        # Create or get Django user
        user, created = User.objects.get_or_create(
            username=uid,
            defaults={
                "email": email,
                "username": uid,
                "first_name": full_name
            }
        )

        # Check if artisan profile exists
        try:
            artisan = Artisan.objects.get(uid=uid)
            return Response({
                "user_id": artisan.id,
                "user_type": "artisan",
                "uid": uid,
                "email": user.email,
                "full_name": artisan.full_name
            })
        except Artisan.DoesNotExist:
            pass

        # Check if employer profile exists
        try:
            employer = Employer.objects.get(user=user)
            return Response({
                "user_id": employer.id,
                "user_type": "employer",
                "uid": uid,
                "email": user.email,
                "full_name": employer.company_name
            })
        except Employer.DoesNotExist:
            pass

        # New user - needs profile completion
        return Response({
            "user_id": None,
            "user_type": "pending",
            "uid": uid,
            "email": user.email,
            "full_name": "",
            "is_new": True
        })


class JobDetailView(APIView):
    def get(self, request, job_id):
        try:
            job = Job.objects.get(id=job_id)
            return Response({
                "id": job.id,
                "title": job.title,
                "description": job.description,
                "location": job.location,
                "deadline": job.deadline,
                "is_expiring_soon": (job.deadline - timezone.now().date()).days <= 2
            })
        except Job.DoesNotExist:
            return Response({"error": "Job not found"}, status=404)


class RegisterProfileView(APIView):
    def post(self, request):
        uid = request.data.get('uid')
        user_type = request.data.get('user_type')  # 'artisan' or 'employer'
        
        try:
            user = User.objects.get(username=uid)
        except User.DoesNotExist:
            return Response({"error": "User not found"}, status=404)

        if user_type == 'artisan':
            artisan, created = Artisan.objects.update_or_create(
                uid=uid,
                defaults={
                    'user': user,
                    'full_name': request.data.get('full_name', ''),
                    'phone': request.data.get('phone', ''),
                    'location': request.data.get('location', ''),
                    'skills': request.data.get('skills', [])
                }
            )
            return Response({
                "message": "Artisan profile saved",
                "user_id": artisan.id,
                "user_type": "artisan"
            })
        
        elif user_type == 'employer':
            employer, created = Employer.objects.update_or_create(
                user=user,
                defaults={
                    'company_name': request.data.get('company_name', ''),
                    'phone': request.data.get('phone', '')
                }
            )
            return Response({
                "message": "Employer profile saved",
                "user_id": employer.id,
                "user_type": "employer"
            })
        
        return Response({"error": "Invalid user_type"}, status=400)


class CreateJobView(APIView):
    def post(self, request):
        from datetime import datetime, timedelta
        
        job = Job.objects.create(
            employer_id=request.data.get('employer'),
            title=request.data.get('title'),
            description=request.data.get('description'),
            location=request.data.get('location'),
            deadline=datetime.now().date() + timedelta(days=30)
        )
        
        return Response({
            "message": "Job created",
            "job_id": job.id
        })