from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework.parsers import MultiPartParser, FormParser
from django.http import JsonResponse
from django.utils import timezone
from django.contrib.auth.models import User
from datetime import datetime, timedelta
from .models import Portfolio, Application, Job, Artisan, Employer
from .serializers import PortfolioSerializer


def test_view(request):
    return JsonResponse({'status': 'ok', 'message': 'Backend is working!'})


class FirebaseLoginView(APIView):
    def post(self, request):
        uid = request.data.get('uid')
        email = request.data.get('email')
        full_name = request.data.get('full_name', '')

        user, created = User.objects.get_or_create(
            username=uid,
            defaults={"email": email, "username": uid, "first_name": full_name}
        )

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

        return Response({
            "user_id": None,
            "user_type": "pending",
            "uid": uid,
            "email": user.email,
            "full_name": "",
            "is_new": True
        })


class RegisterProfileView(APIView):
    def post(self, request):
        uid = request.data.get('uid')
        user_type = request.data.get('user_type')
        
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
                "company": job.company,
                "deadline": job.deadline,
                "is_expiring_soon": (job.deadline - timezone.now().date()).days <= 2,
            })
        return Response(data)


class CreateJobView(APIView):
    def post(self, request):
        try:
            employer_id = request.data.get('employer') or request.data.get('employer_id')
            employer = None

            if employer_id:
                try:
                    employer = Employer.objects.get(id=employer_id)
                except Employer.DoesNotExist:
                    employer = None

            if not employer and getattr(request.user, 'is_authenticated', False):
                try:
                    employer = request.user.employer_profile
                except Employer.DoesNotExist:
                    employer = None

            if not employer:
                uid = request.data.get('uid')
                if uid:
                    try:
                        user = User.objects.get(username=uid)
                    except User.DoesNotExist:
                        user = None
                    if user:
                        employer, _ = Employer.objects.get_or_create(
                            user=user,
                            defaults={'company_name': request.data.get('company_name', 'Your Company')}
                        )

            if not employer:
                return Response({
                    "message": "You need an employer account to post jobs.",
                    "success": False
                }, status=400)

            title = (request.data.get('title') or '').strip()
            description = (request.data.get('description') or '').strip()
            location = (request.data.get('location') or '').strip()
            company = (request.data.get('company') or employer.company_name or '').strip()

            if not title or not description or not location:
                return Response({
                    "message": "Title, description, and location are required.",
                    "success": False
                }, status=400)

            skills_required = request.data.get('skills_required')
            if isinstance(skills_required, str):
                skills_required = [item.strip() for item in skills_required.split(',') if item.strip()]
            elif skills_required is None:
                skills_required = []

            job = Job.objects.create(
                employer=employer,
                title=title,
                description=description,
                location=location,
                company=company,
                skills_required=skills_required,
                deadline=datetime.now().date() + timedelta(days=30)
            )
            return Response({
                "message": "Job created successfully",
                "job_id": job.id,
                "success": True,
                "company": job.company,
                "title": job.title
            })
        except Exception as e:
            return Response({
                "message": f"Error creating job: {str(e)}",
                "success": False
            }, status=400)


class JobDetailView(APIView):
    def get(self, request, job_id):
        try:
            job = Job.objects.get(id=job_id)
            return Response({
                "id": job.id,
                "title": job.title,
                "description": job.description,
                "location": job.location,
                "company": job.company,
                "deadline": job.deadline,
                "is_expiring_soon": (job.deadline - timezone.now().date()).days <= 2
            })
        except Job.DoesNotExist:
            return Response({"error": "Job not found"}, status=404)


class MatchJobsView(APIView):
    def get(self, request):
        artisan_id = request.GET.get('artisan')
        if not artisan_id:
            return Response({"error": "Artisan ID required"}, status=400)

        try:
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
                        "location": job.location,
                        "company": job.company,
                        "deadline": job.deadline,
                        "is_expiring_soon": (job.deadline - timezone.now().date()).days <= 2,
                        "match_score": score
                    })

            return Response(sorted(matched_jobs, key=lambda x: -x['match_score']))
        except Exception as e:
            return Response({"error": str(e)}, status=400)


class UploadPortfolioView(APIView):
    parser_classes = (MultiPartParser, FormParser)

    def post(self, request):
        try:
            serializer = PortfolioSerializer(data=request.data)
            if serializer.is_valid():
                serializer.save()
                return Response({
                    "message": "Portfolio uploaded successfully",
                    "success": True,
                    "data": serializer.data
                })
            return Response({
                "message": "Invalid data",
                "success": False,
                "errors": serializer.errors
            }, status=400)
        except Exception as e:
            return Response({
                "message": f"Error: {str(e)}",
                "success": False
            }, status=500)


class PortfolioListView(APIView):
    def get(self, request):
        artisan_id = request.GET.get('artisan')
        if artisan_id:
            portfolios = Portfolio.objects.filter(artisan_id=artisan_id)
        else:
            portfolios = Portfolio.objects.all()
        serializer = PortfolioSerializer(portfolios, many=True)
        return Response(serializer.data)


class ApplyJobView(APIView):
    def post(self, request):
        try:
            application = Application.objects.create(
                job_id=request.data.get('job'),
                artisan_id=request.data.get('artisan'),
                status='applied'
            )
            return Response({
                "message": "Application submitted successfully",
                "success": True,
                "application_id": application.id
            })
        except Exception as e:
            return Response({
                "message": f"Error: {str(e)}",
                "success": False
            }, status=400)


class UserApplicationsView(APIView):
    def get(self, request):
        artisan_id = request.GET.get('artisan')
        if not artisan_id:
            return Response({"error": "Artisan ID required"}, status=400)
        
        apps = Application.objects.filter(artisan_id=artisan_id)
        data = []
        for app in apps:
            data.append({
                "id": app.id,
                "job_id": app.job_id,
                "status": app.status,
                "applied_at": app.applied_at
            })
        return Response(data)
