from django.contrib.auth.models import User
from django.urls import reverse
from rest_framework.test import APITestCase

from .models import Employer, Job


class CreateJobViewTests(APITestCase):
    def test_create_job_uses_authenticated_employer_profile(self):
        user = User.objects.create_user(username='employer-user', email='employer@example.com', password='secret123')
        employer = Employer.objects.create(user=user, company_name='Bright Nails Studio')

        self.client.force_authenticate(user=user)
        response = self.client.post(reverse('create_job'), {
            'title': 'Senior Barber Needed',
            'description': 'Need an experienced barber for a busy salon.',
            'location': 'Buea',
            'company': 'Bright Nails Studio',
            'skills_required': ['Fade', 'Beard Trim']
        })

        self.assertEqual(response.status_code, 200)
        data = response.json()
        self.assertTrue(data['success'])
        self.assertEqual(Job.objects.count(), 1)
        self.assertEqual(Job.objects.get().employer, employer)
        self.assertEqual(Job.objects.get().status, 'pending')
        self.assertFalse(Job.objects.get().is_approved)

    def test_create_job_creates_employer_profile_from_uid_when_missing(self):
        user = User.objects.create_user(username='firebase-user', email='firebase@example.com', password='secret123')

        response = self.client.post(reverse('create_job'), {
            'uid': 'firebase-user',
            'email': 'firebase@example.com',
            'user_type': 'employer',
            'company_name': 'Bright Nails Studio',
            'title': 'Senior Barber Needed',
            'description': 'Need an experienced barber for a busy salon.',
            'location': 'Buea',
            'company': 'Bright Nails Studio',
            'skills_required': ['Fade', 'Beard Trim']
        })

        self.assertEqual(response.status_code, 200)
        data = response.json()
        self.assertTrue(data['success'])
        self.assertTrue(Employer.objects.filter(user=user).exists())
        self.assertEqual(Job.objects.count(), 1)

    def test_admin_can_approve_jobs_and_suspend_users(self):
        admin_user = User.objects.create_user(username='admin-user', email='admin@example.com', password='secret123', is_staff=True, is_superuser=True)
        employer_user = User.objects.create_user(username='employer-user-2', email='employer2@example.com', password='secret123')
        Employer.objects.create(user=employer_user, company_name='Bright Nails Studio')

        self.client.force_authenticate(admin_user)

        create_job_response = self.client.post(reverse('create_job'), {
            'employer': employer_user.employer_profile.id,
            'title': 'Senior Barber Needed',
            'description': 'Need an experienced barber for a busy salon.',
            'location': 'Buea',
            'company': 'Bright Nails Studio',
        })
        self.assertEqual(create_job_response.status_code, 200)
        job_id = create_job_response.json()['job_id']

        pending_response = self.client.get(reverse('pending_jobs'))
        self.assertEqual(pending_response.status_code, 200)
        self.assertEqual(len(pending_response.json()), 1)

        approve_response = self.client.patch(reverse('approve_job', args=[job_id]))
        self.assertEqual(approve_response.status_code, 200)
        self.assertEqual(approve_response.json()['status'], 'approved')

        users_response = self.client.get(reverse('user_list'))
        self.assertEqual(users_response.status_code, 200)
        self.assertGreaterEqual(len(users_response.json()), 2)

        suspend_response = self.client.patch(reverse('suspend_user', args=[employer_user.id]))
        self.assertEqual(suspend_response.status_code, 200)
        self.assertFalse(suspend_response.json()['is_active'])
