# Python_backend/api/views.py

from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework.parsers import MultiPartParser, FormParser
from drf_yasg.utils import swagger_auto_schema
from django.http import JsonResponse
from django.utils import timezone
from django.contrib.auth.models import User
from django.contrib.auth.hashers import check_password
from datetime import datetime, timedelta
import secrets
from .models import Portfolio, Application, Job, Artisan, Employer, Notification, PasswordResetToken
from .serializers import (
    ApplicationCreateSerializer, ApplicationSerializer, ApplicationStatusSerializer,
    ArtisanSerializer, EmployerSerializer, JobCreateSerializer, JobSerializer,
    LoginRequestSerializer, PasswordResetConfirmSerializer, PasswordResetRequestSerializer,
    PortfolioSerializer, RegisterRequestSerializer,
)


# ============================================================
# TEST VIEW
# ============================================================
def test_view(request):
    return JsonResponse({'status': 'ok', 'message': 'Backend is working!'})


# ============================================================
# DJANGO AUTH - LOGIN (Email/Password)
# ============================================================
class LoginView(APIView):
    @swagger_auto_schema(request_body=LoginRequestSerializer, operation_summary='Log in with email and password')
    def post(self, request):
        email = request.data.get('email')
        password = request.data.get('password')
        
        print(f"🔑 Login attempt: {email}")
        
        try:
            user = User.objects.get(email=email)
            
            if not check_password(password, user.password):
                print(f"❌ Invalid password for: {email}")
                return Response({"message": "Invalid password"}, status=400)
            
            print(f"✅ User found: {user.email}")
            
            # Check if user is artisan or employer
            try:
                artisan = Artisan.objects.get(user=user)
                user_type = 'artisan'
                user_id = artisan.id
                full_name = artisan.full_name
                print(f"✅ Artisan found: {full_name}")
            except Artisan.DoesNotExist:
                try:
                    employer = Employer.objects.get(user=user)
                    user_type = 'employer'
                    user_id = employer.id
                    full_name = employer.company_name
                    print(f"✅ Employer found: {full_name}")
                except Employer.DoesNotExist:
                    print(f"❌ No profile found for: {email}")
                    return Response({"message": "User profile not found"}, status=404)
            
            return Response({
                "user_id": user_id,
                "user_type": user_type,
                "email": user.email,
                "full_name": full_name,
                "message": "Login successful"
            })
            
        except User.DoesNotExist:
            print(f"❌ User not found: {email}")
            return Response({"message": "User not found"}, status=404)
        except Exception as e:
            print(f"❌ Login error: {str(e)}")
            return Response({"message": str(e)}, status=400)


# ============================================================
# DJANGO AUTH - REGISTER (Email/Password)
# ============================================================
class RegisterView(APIView):
    @swagger_auto_schema(request_body=RegisterRequestSerializer, operation_summary='Register an artisan or employer')
    def post(self, request):
        full_name = request.data.get('full_name')
        email = request.data.get('email')
        password = request.data.get('password')
        phone = request.data.get('phone', '')
        user_type = request.data.get('user_type', 'artisan')
        company_name = request.data.get('company_name', '')
        
        print(f"📝 Register attempt: {email} as {user_type}")
        
        # Validate
        if not full_name or not email or not password:
            return Response({"message": "Full name, email and password are required"}, status=400)
        
        if User.objects.filter(email=email).exists():
            print(f"❌ Email already registered: {email}")
            return Response({"message": "Email already registered"}, status=400)
        
        try:
            # Create user
            user = User.objects.create_user(
                username=email,
                email=email,
                password=password,
                first_name=full_name
            )
            print(f"✅ User created: {user.email}")
            
            # Create profile
            if user_type == 'artisan':
                artisan = Artisan.objects.create(
                    user=user,
                    uid=user.username,
                    full_name=full_name,
                    phone=phone
                )
                user_id = artisan.id
                print(f"✅ Artisan profile created: {artisan.full_name}")
            else:
                employer = Employer.objects.create(
                    user=user,
                    uid=user.username,
                    company_name=company_name or full_name,
                    phone=phone
                )
                user_id = employer.id
                print(f"✅ Employer profile created: {employer.company_name}")
            
            return Response({
                "user_id": user_id,
                "user_type": user_type,
                "email": user.email,
                "full_name": user.first_name,
                "message": "Registration successful"
            }, status=201)
            
        except Exception as e:
            print(f"❌ Register error: {str(e)}")
            return Response({"message": str(e)}, status=400)


class PasswordResetRequestView(APIView):
    @swagger_auto_schema(request_body=PasswordResetRequestSerializer, operation_summary='Create a password reset token')
    def post(self, request):
        email = request.data.get('email', '').strip()
        user = User.objects.filter(email=email).first()
        if user:
            token = secrets.token_urlsafe(48)
            reset = PasswordResetToken.objects.create(
                user=user, token=token, expires_at=timezone.now() + timedelta(hours=1)
            )
            reset_url = f'http://localhost:5500/index.html?token={reset.token}'
            print(f'[Auth] Development password reset link for {email}: {reset_url}')
        return Response({'message': 'If an account exists for that email, a reset link was generated.'})


class PasswordResetConfirmView(APIView):
    @swagger_auto_schema(request_body=PasswordResetConfirmSerializer, operation_summary='Reset a password with a valid token')
    def post(self, request):
        token = request.data.get('token')
        new_password = request.data.get('new_password', '')
        reset = PasswordResetToken.objects.select_related('user').filter(token=token).first()
        if not reset or reset.expires_at < timezone.now():
            return Response({'message': 'Invalid or expired reset token.'}, status=400)
        if len(new_password) < 6:
            return Response({'message': 'Password must be at least 6 characters.'}, status=400)
        reset.user.set_password(new_password)
        reset.user.save(update_fields=['password'])
        reset.delete()
        return Response({'message': 'Password reset successful.'})


# ============================================================
# FIREBASE LOGIN (Google)
# ============================================================
class FirebaseLoginView(APIView):
    def post(self, request):
        uid = request.data.get('uid')
        email = request.data.get('email')
        full_name = request.data.get('full_name', '')
        user_type = request.data.get('user_type', 'artisan')

        print(f"🔑 Firebase login: {email}")

        # Create or get Django user
        user, created = User.objects.get_or_create(
            username=uid,
            defaults={
                "email": email,
                "username": uid,
                "first_name": full_name
            }
        )

        # Check Artisan
        try:
            artisan = Artisan.objects.get(uid=uid)
            return Response({
                "user_id": artisan.id,
                "user_type": "artisan",
                "uid": uid,
                "email": user.email,
                "full_name": artisan.full_name,
                "is_new": False
            })
        except Artisan.DoesNotExist:
            pass

        # Check Employer
        try:
            employer = Employer.objects.get(uid=uid)
            return Response({
                "user_id": employer.id,
                "user_type": "employer",
                "uid": uid,
                "email": user.email,
                "full_name": employer.company_name,
                "is_new": False
            })
        except Employer.DoesNotExist:
            pass

        # New user - return pending
        return Response({
            "user_id": None,
            "user_type": user_type,
            "uid": uid,
            "email": user.email,
            "full_name": "",
            "is_new": True
        })


# ============================================================
# REGISTER PROFILE (Firebase/Google)
# ============================================================
class RegisterProfileView(APIView):
    def post(self, request):
        uid = request.data.get('uid')
        user_type = request.data.get('user_type')
        
        print(f"📝 Firebase profile register: {uid} as {user_type}")
        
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
                "user_type": "artisan",
            })
        
        elif user_type == 'employer':
            employer, created = Employer.objects.update_or_create(
                uid=uid,
                defaults={
                    'user': user,
                    'company_name': request.data.get('company_name', ''),
                    'phone': request.data.get('phone', ''),
                    'location': request.data.get('location', '')
                }
            )
            return Response({
                "message": "Employer profile saved",
                "user_id": employer.id,
                "user_type": "employer",
            })
        
        return Response({"error": "Invalid user_type"}, status=400)


# ============================================================
# CREATE JOB
# ============================================================
class CreateJobView(APIView):
    @swagger_auto_schema(request_body=JobCreateSerializer, operation_summary='Create a pending job')
    def post(self, request):
        employer_id = request.data.get('employer')
        print(f"[Jobs] Create request received for employer={employer_id}: {request.data}")

        employer = None
        if employer_id:
            employer = Employer.objects.filter(id=employer_id).first()

        # Browser clients normally send the employer profile id.  These two
        # fallbacks also support authenticated and Firebase clients which only
        # identify the Django user / Firebase UID.
        if employer is None and getattr(request.user, 'is_authenticated', False):
            employer = Employer.objects.filter(user=request.user).first()
        if employer is None and request.data.get('uid'):
            uid = request.data['uid']
            user = User.objects.filter(username=uid).first()
            if user:
                employer, _ = Employer.objects.get_or_create(
                    user=user,
                    defaults={
                        'uid': uid,
                        'company_name': request.data.get('company_name') or request.data.get('company') or user.first_name,
                    },
                )

        if employer is None:
            print(f"[Jobs] Create rejected: no employer profile for employer={employer_id}")
            return Response({
                "message": "Only employers can post jobs. Please create an employer account.",
                "success": False
            }, status=403)
        
        try:
            job = Job.objects.create(
                employer=employer,
                title=request.data.get('title'),
                description=request.data.get('description'),
                location=request.data.get('location'),
                company=request.data.get('company', ''),
                skills_required=request.data.get('skills_required', []),
                status='pending',
                is_approved=False,
                is_active=True,
                deadline=datetime.now().date() + timedelta(days=30)
            )
            print(
                f"[Jobs] Created job id={job.id}, employer={employer.id}, "
                f"status={job.status}, is_approved={job.is_approved}, is_active={job.is_active}"
            )
            
            return Response({
                "message": "Job created successfully! Pending admin approval.",
                "job_id": job.id,
                "success": True
            })
        except Exception as e:
            print(f"[Jobs] Create failed for employer={employer_id}: {e}")
            return Response({
                "message": f"Error creating job: {str(e)}",
                "success": False
            }, status=400)


# ============================================================
# UPLOAD PORTFOLIO
# ============================================================
class UploadPortfolioView(APIView):
    parser_classes = (MultiPartParser, FormParser)

    @swagger_auto_schema(request_body=PortfolioSerializer, responses={200: PortfolioSerializer}, operation_summary='Upload an artisan portfolio')
    def post(self, request):
        artisan_id = request.data.get('artisan_id')
        
        try:
            artisan = Artisan.objects.get(id=artisan_id)
        except Artisan.DoesNotExist:
            return Response({
                "message": "Only artisans can upload portfolios. Please create an artisan account.",
                "success": False
            }, status=403)
        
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


# ============================================================
# PORTFOLIO LIST
# ============================================================
class PortfolioListView(APIView):
    @swagger_auto_schema(responses={200: PortfolioSerializer(many=True)}, operation_summary='List portfolios')
    def get(self, request):
        artisan_id = request.GET.get('artisan')
        if artisan_id:
            try:
                portfolios = Portfolio.objects.filter(artisan_id=artisan_id)
                serializer = PortfolioSerializer(portfolios, many=True)
                return Response(serializer.data)
            except Exception as e:
                return Response({"error": str(e)}, status=400)
        else:
            portfolios = Portfolio.objects.all()
            serializer = PortfolioSerializer(portfolios, many=True)
            return Response(serializer.data)


# ============================================================
# PORTFOLIO DETAIL (Delete)
# ============================================================
class PortfolioDetailView(APIView):
    @swagger_auto_schema(responses={200: PortfolioSerializer}, operation_summary='Update portfolio verification')
    def patch(self, request, pk):
        portfolio = Portfolio.objects.filter(id=pk).first()
        if not portfolio:
            return Response({"error": "Portfolio not found"}, status=404)
        portfolio.is_verified = request.data.get('is_verified', portfolio.is_verified)
        portfolio.verification_status = request.data.get('verification_status', portfolio.verification_status)
        portfolio.save(update_fields=['is_verified', 'verification_status'])
        return Response(PortfolioSerializer(portfolio).data)

    def delete(self, request, pk):
        try:
            portfolio = Portfolio.objects.get(id=pk)
            portfolio.delete()
            return Response({"message": "Portfolio deleted successfully"}, status=200)
        except Portfolio.DoesNotExist:
            return Response({"error": "Portfolio not found"}, status=404)
        except Exception as e:
            return Response({"error": str(e)}, status=400)


# ============================================================
# JOB LIST
# ============================================================
class JobListView(APIView):
    @swagger_auto_schema(responses={200: JobSerializer(many=True)}, operation_summary='List approved jobs')
    def get(self, request):
        jobs = Job.objects.filter(is_active=True, status='approved', is_approved=True)
        print(f"[Jobs] Artisan list requested; returning {jobs.count()} approved active jobs")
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


# ============================================================
# ADMIN JOB MANAGEMENT
# ============================================================
def serialize_admin_job(job):
    """Return the fields the standalone admin dashboard needs."""
    return {
        "id": job.id,
        "title": job.title,
        "description": job.description,
        "location": job.location,
        "company": job.company,
        "skills_required": job.skills_required,
        "deadline": job.deadline,
        "status": job.status,
        "is_approved": job.is_approved,
        "is_active": job.is_active,
        "employer": job.employer_id,
        "employer_name": job.employer.company_name,
        "created_at": job.created_at,
    }


class AdminJobListView(APIView):
    """List every job for the admin dashboard, including pending jobs."""
    @swagger_auto_schema(responses={200: JobSerializer(many=True)}, operation_summary='List jobs for administration')
    def get(self, request):
        status = request.GET.get('status')
        jobs = Job.objects.select_related('employer').order_by('-created_at')
        if status:
            jobs = jobs.filter(status=status)
        print(f"[Admin Jobs] List requested status={status or 'all'}; returning {jobs.count()} jobs")
        return Response([serialize_admin_job(job) for job in jobs])


class AdminDashboardStatsView(APIView):
    """Return live counts for the admin dashboard."""
    @swagger_auto_schema(operation_summary='Get live admin dashboard counts')
    def get(self, request):
        today = timezone.now().date()
        return Response({
            'total_users': User.objects.count(),
            'total_jobs': Job.objects.count(),
            'pending_jobs': Job.objects.filter(status='pending', is_approved=False).count(),
            'total_portfolios': Portfolio.objects.count(),
            'total_applications': Application.objects.count(),
            'new_users_today': User.objects.filter(date_joined__date=today).count(),
            'new_jobs_today': Job.objects.filter(created_at__date=today).count(),
            'new_portfolios_today': Portfolio.objects.filter(created_at__date=today).count(),
        })


class AdminJobDetailView(APIView):
    """Approve, reject, update, or delete jobs from the admin dashboard."""
    def get_object(self, job_id):
        try:
            return Job.objects.select_related('employer').get(id=job_id)
        except Job.DoesNotExist:
            return None

    def patch(self, request, job_id):
        job = self.get_object(job_id)
        if not job:
            return Response({"message": "Job not found"}, status=404)

        allowed_fields = {'status', 'is_approved', 'is_active'}
        changes = {field: request.data[field] for field in allowed_fields if field in request.data}
        if not changes:
            return Response({"message": "No supported job fields supplied"}, status=400)

        for field, value in changes.items():
            setattr(job, field, value)
        job.save(update_fields=[*changes.keys()])
        print(f"[Admin Jobs] Updated job id={job.id}: {changes}; now status={job.status}, "
              f"is_approved={job.is_approved}, is_active={job.is_active}")
        return Response(serialize_admin_job(job))

    def delete(self, request, job_id):
        job = self.get_object(job_id)
        if not job:
            return Response({"message": "Job not found"}, status=404)
        print(f"[Admin Jobs] Deleting job id={job.id}, title={job.title!r}")
        job.delete()
        return Response(status=204)


class PendingJobListView(AdminJobListView):
    """Compatibility endpoint for admin clients that request only pending jobs."""
    @swagger_auto_schema(responses={200: JobSerializer(many=True)}, operation_summary='List pending jobs')
    def get(self, request):
        jobs = Job.objects.select_related('employer').filter(
            status='pending', is_approved=False
        ).order_by('-created_at')
        print(f"[Admin Jobs] Pending list requested; returning {jobs.count()} jobs")
        return Response([serialize_admin_job(job) for job in jobs])


class ApproveJobView(AdminJobDetailView):
    """Compatibility action that publishes a pending job."""
    def patch(self, request, job_id):
        job = self.get_object(job_id)
        if not job:
            return Response({"message": "Job not found"}, status=404)
        job.status = 'approved'
        job.is_approved = True
        job.is_active = True
        job.save(update_fields=['status', 'is_approved', 'is_active'])
        Notification.objects.create(
            recipient=job.employer.user,
            message=f'Your job "{job.title}" has been approved and published.',
            notification_type='job_approved',
        )
        print(f"[Admin Jobs] Approved job id={job.id}")
        return Response(serialize_admin_job(job))


class AdminUserListView(APIView):
    """Minimal user list used by the standalone admin dashboard."""
    @swagger_auto_schema(responses={200: ArtisanSerializer(many=True)}, operation_summary='List platform users')
    def get(self, request):
        users = User.objects.order_by('-date_joined')
        data = []
        for user in users:
            artisan = getattr(user, 'artisan_profile', None)
            employer = getattr(user, 'employer_profile', None)
            profile = employer or artisan
            data.append({
                'id': user.id,
                'email': user.email,
                'full_name': profile.company_name if employer else (profile.full_name if artisan else user.get_full_name()),
                'user_type': 'employer' if employer else ('artisan' if artisan else 'admin'),
                'is_active': user.is_active,
                'created_at': user.date_joined,
            })
        print(f"[Admin Users] List requested; returning {len(data)} users")
        return Response(data)


class AdminUserDetailView(APIView):
    def patch(self, request, user_id):
        user = User.objects.filter(id=user_id).first()
        if not user:
            return Response({'message': 'User not found'}, status=404)
        # A body-less PATCH is kept as a compatibility shorthand for suspend.
        user.is_active = request.data.get('is_active', False)
        user.save(update_fields=['is_active'])
        print(f"[Admin Users] Updated user id={user.id}, is_active={user.is_active}")
        return Response({'id': user.id, 'is_active': user.is_active})

    def delete(self, request, user_id):
        user = User.objects.filter(id=user_id).first()
        if not user:
            return Response({'message': 'User not found'}, status=404)
        user.delete()
        return Response(status=204)


# ============================================================
# JOB DETAIL
# ============================================================
class JobDetailView(APIView):
    def get(self, request, job_id):
        try:
            job = Job.objects.get(id=job_id, is_active=True, status='approved', is_approved=True)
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


# ============================================================
# MATCH JOBS
# ============================================================
class MatchJobsView(APIView):
    def get(self, request):
        artisan_id = request.GET.get('artisan')
        if not artisan_id:
            return Response({"error": "Artisan ID required"}, status=400)

        try:
            portfolios = Portfolio.objects.filter(artisan_id=artisan_id)
            jobs = Job.objects.filter(is_active=True, status='approved', is_approved=True)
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


# ============================================================
# APPLY JOB
# ============================================================
class ApplyJobView(APIView):
    @swagger_auto_schema(request_body=ApplicationCreateSerializer, operation_summary='Apply to an approved job')
    def post(self, request):
        try:
            job_id = request.data.get('job')
            artisan_id = request.data.get('artisan')
            if not Job.objects.filter(id=job_id, is_active=True, status='approved', is_approved=True).exists():
                return Response({'message': 'This job is not available.'}, status=400)
            if not Artisan.objects.filter(id=artisan_id).exists():
                return Response({'message': 'A valid artisan profile is required.'}, status=400)
            if Application.objects.filter(job_id=job_id, artisan_id=artisan_id).exists():
                return Response({'message': 'You already applied for this job.'}, status=400)
            application = Application.objects.create(
                job_id=job_id,
                artisan_id=artisan_id,
                status='applied',
                cover_letter=request.data.get('cover_letter', ''),
            )
            return Response({
                "message": "Application submitted successfully",
                "success": True,
                "application_id": application.id,
                "status": application.status,
            })
        except Exception as e:
            return Response({
                "message": f"Error: {str(e)}",
                "success": False
            }, status=400)


# ============================================================
# USER APPLICATIONS
# ============================================================
class UserApplicationsView(APIView):
    @swagger_auto_schema(operation_summary='List an artisan\'s applications')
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


class AdminApplicationListView(APIView):
    @swagger_auto_schema(responses={200: ApplicationSerializer(many=True)}, operation_summary='List applications, optionally filtered by employer')
    def get(self, request):
        applications = Application.objects.select_related('artisan', 'job', 'artisan__user', 'job__employer')
        employer_id = request.GET.get('employer')
        if employer_id:
            applications = applications.filter(job__employer_id=employer_id)
        applications = applications.order_by('-applied_at')
        return Response([{
            'id': application.id,
            'job_id': application.job_id,
            'artisan_id': application.artisan_id,
            'artisan_name': application.artisan.full_name,
            'job_title': application.job.title,
            'status': application.status,
            'cover_letter': application.cover_letter,
            'applied_at': application.applied_at,
        } for application in applications])


class AdminApplicationDetailView(APIView):
    @swagger_auto_schema(request_body=ApplicationStatusSerializer, operation_summary='Update an application status')
    def patch(self, request, application_id):
        application = Application.objects.select_related('artisan', 'job').filter(id=application_id).first()
        if not application:
            return Response({'message': 'Application not found'}, status=404)
        status = request.data.get('status')
        if status not in dict(Application.STATUS_CHOICES):
            return Response({'message': 'Invalid application status'}, status=400)
        application.status = status
        application.save(update_fields=['status'])
        if status == 'accepted':
            Notification.objects.create(
                recipient=application.artisan.user,
                message=f'Your application for "{application.job.title}" was approved.',
                notification_type='application_approved',
            )
        return Response({'id': application.id, 'status': application.status})

    def delete(self, request, application_id):
        application = Application.objects.filter(id=application_id).first()
        if not application:
            return Response({'message': 'Application not found'}, status=404)
        application.delete()
        return Response(status=204)


class NotificationListView(APIView):
    @swagger_auto_schema(operation_summary='List notifications for a profile')
    def get(self, request):
        user_id = request.GET.get('user')
        role = request.GET.get('role', 'artisan')
        if not user_id:
            return Response({'error': 'User ID required'}, status=400)
        profile_model = Employer if role == 'employer' else Artisan
        profile = profile_model.objects.filter(id=user_id).select_related('user').first()
        if not profile:
            return Response([])
        notifications = Notification.objects.filter(recipient=profile.user)
        return Response([{
            'id': item.id,
            'message': item.message,
            'notification_type': item.notification_type,
            'is_read': item.is_read,
            'created_at': item.created_at,
        } for item in notifications])
