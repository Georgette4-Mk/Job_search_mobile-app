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
