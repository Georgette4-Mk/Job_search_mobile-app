from datetime import timedelta

from django.contrib.auth.models import User
from django.shortcuts import get_object_or_404
from django.utils import timezone
from rest_framework.decorators import api_view
from rest_framework.parsers import MultiPartParser, FormParser
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import Job, JobApplication, Portfolio


@api_view(['GET'])
def test_view(request):
    """Test endpoint to verify backend is running"""
    return Response({'status': 'ok', 'message': 'Backend is working!'})


class UploadPortfolioView(APIView):
    parser_classes = (MultiPartParser, FormParser)

    def post(self, request):
        title = request.data.get('title')
        image_url = request.data.get('imageUrl')
        proof_url = request.data.get('proofUrl')
        user_id = request.data.get('artisan') or request.data.get('user')

        if not title or not image_url or not proof_url or not user_id:
            return Response({'success': False, 'message': 'Missing required portfolio fields'}, status=400)

        try:
            user = User.objects.get(pk=user_id)
        except User.DoesNotExist:
            return Response({'success': False, 'message': 'User not found'}, status=404)

        Portfolio.objects.create(
            user=user,
            title=title,
            description=f"Final image: {image_url}\nProof image: {proof_url}",
            file="",
        )

        return Response({'success': True, 'message': 'Portfolio uploaded successfully'})


class PortfolioListView(APIView):
    def get(self, request):
        user_id = request.GET.get('artisan') or request.GET.get('user')
        portfolios = Portfolio.objects.all()
        if user_id:
            portfolios = portfolios.filter(user_id=user_id)

        return Response([
            {
                'id': item.id,
                'title': item.title,
                'description': item.description,
                'user_id': item.user_id,
            }
            for item in portfolios
        ])


class ApplyJobView(APIView):
    def post(self, request):
        job_id = request.data.get('job')
        artisan_id = request.data.get('artisan')

        if not job_id or not artisan_id:
            return Response({'success': False, 'message': 'Missing job or artisan id'}, status=400)

        job = get_object_or_404(Job, pk=job_id)
        user = get_object_or_404(User, pk=artisan_id)

        application, created = JobApplication.objects.get_or_create(
            job=job,
            applicant=user,
            defaults={
                'status': 'APPLIED',
            },
        )

        if created:
            return Response({'success': True, 'message': 'Application submitted successfully'})

        return Response({'success': False, 'message': 'You have already applied for this job'})


class UserApplicationsView(APIView):
    def get(self, request):
        artisan_id = request.GET.get('artisan') or request.GET.get('user')
        if not artisan_id:
            return Response({'success': False, 'message': 'Missing artisan id'}, status=400)

        applications = JobApplication.objects.filter(applicant_id=artisan_id)
        return Response([
            {
                'id': app.job_id,
                'job_title': app.job.job_title,
                'status': app.status,
                'applied_at': app.applied_at.isoformat(),
            }
            for app in applications
        ])


class JobListView(APIView):
    def get(self, request):
        title = request.GET.get('title')
        location = request.GET.get('location')
        employer_id = request.GET.get('employer')

        jobs = Job.objects.all()

        if title:
            jobs = jobs.filter(job_title__icontains=title)
        if location:
            jobs = jobs.filter(location__icontains=location)
        if employer_id:
            jobs = jobs.filter(employer_id=employer_id)

        return Response([
            {
                'id': job.id,
                'title': job.job_title,
                'company': job.job_name,
                'description': job.description,
                'location': job.location,
                'deadline': job.deadline.isoformat(),
                'is_expiring_soon': (job.deadline - timezone.now().date()).days <= 2,
                'posted_by': {
                    'id': job.employer_id,
                    'username': job.employer.username,
                },
            }
            for job in jobs
        ])


class JobDetailView(APIView):
    def get(self, request, job_id):
        job = get_object_or_404(Job, pk=job_id)
        applications = JobApplication.objects.filter(job=job)

        return Response({
            'id': job.id,
            'title': job.job_title,
            'company': job.job_name,
            'description': job.description,
            'location': job.location,
            'deadline': job.deadline.isoformat(),
            'is_expiring_soon': (job.deadline - timezone.now().date()).days <= 2,
            'posted_by': {
                'id': job.employer_id,
                'username': job.employer.username,
            },
            'applications': [
                {
                    'id': app.id,
                    'applicant_id': app.applicant_id,
                    'applicant_username': app.applicant.username,
                    'status': app.status,
                    'applied_at': app.applied_at.isoformat(),
                }
                for app in applications
            ],
        })


class MatchJobsView(APIView):
    def get(self, request):
        artisan_id = request.GET.get('artisan')
        portfolios = Portfolio.objects.filter(user_id=artisan_id) if artisan_id else Portfolio.objects.none()
        jobs = Job.objects.all()

        if not portfolios.exists():
            return Response([
                {
                    'id': job.id,
                    'title': job.job_title,
                    'company': job.job_name,
                    'description': job.description,
                    'location': job.location,
                    'deadline': job.deadline.isoformat(),
                    'is_expiring_soon': (job.deadline - timezone.now().date()).days <= 2,
                }
                for job in jobs
            ])

        matched_jobs = []

        for job in jobs:
            score = 0
            for p in portfolios:
                if p.title.lower() in job.job_title.lower():
                    score += 2
                if p.title.lower() in job.description.lower():
                    score += 1
            if score > 0:
                matched_jobs.append({
                    'id': job.id,
                    'title': job.job_title,
                    'company': job.job_name,
                    'description': job.description,
                    'location': job.location,
                    'deadline': job.deadline.isoformat(),
                    'is_expiring_soon': (job.deadline - timezone.now().date()).days <= 2,
                    'match_score': score,
                })

        return Response(sorted(matched_jobs, key=lambda x: -x['match_score']))


class FirebaseLoginView(APIView):
    def post(self, request):
        uid = request.data.get('uid')
        email = request.data.get('email')

        if not uid or not email:
            return Response({'success': False, 'message': 'Missing uid or email'}, status=400)

        user, _ = User.objects.get_or_create(
            username=uid,
            defaults={
                'email': email,
            },
        )

        return Response({
            'success': True,
            'user_id': user.id,
            'email': user.email,
        })


class RegisterProfileView(APIView):
    def post(self, request):
        uid = request.data.get('uid')
        if not uid:
            return Response({'success': False, 'message': 'Missing uid'}, status=400)

        try:
            user = User.objects.get(username=uid)
        except User.DoesNotExist:
            return Response({'success': False, 'message': 'User not found'}, status=404)

        return Response({'success': True, 'message': 'Profile registered', 'user_id': user.id})


class CreateJobView(APIView):
    def post(self, request):
        employer_id = request.data.get('employer')
        title = request.data.get('title')
        description = request.data.get('description')
        location = request.data.get('location')
        company = request.data.get('company') or request.data.get('job_name') or 'Unknown'

        if not employer_id or not title or not description or not location:
            return Response({'success': False, 'message': 'Missing required job fields'}, status=400)

        employer = get_object_or_404(User, pk=employer_id)
        job = Job.objects.create(
            employer=employer,
            job_title=title,
            job_name=company,
            description=description,
            location=location,
            deadline=timezone.now().date() + timedelta(days=30),
        )

        return Response({'success': True, 'message': 'Job created', 'job_id': job.id})
